unit dpcc.IDE.Completion.Templates;

// Code-Vorlagen der IDE in der Liste (T3, nur Betriebsart Plugin), Teil mit Open Tools API: liest die Vorlagen der
// Sprache Delphi aus IOTACodeTemplateServices (dieselben, die die IDE geladen hat, auch die eigenen des Nutzers) einmal
// im Hauptthread in die Abschrift (TDpccTemplateStore), neu nach einer Änderungsmeldung der IDE
// (IOTATemplateChangeNotifier) bzw. wenn die Quelle sie ungelesen braucht; das Lesen ist eingereiht, nie Teil einer
// Anfrage. Einsetzen über die IDE (InsertCode an der Cursorstelle): Punkte, Sync Edit und Skripte der Vorlage
// verhalten sich wie beim Einsetzen durch die IDE. Die Vorlagen-Optionen der IDE fasst dpcc nicht an.
// TDpccTemplateDescriber: Doku-Fenster neben der Liste (P1) zeigt bei einer Vorlage die Kurzform ihres Codes, sonst
// fragt es die Serverquelle.

interface

uses
  System.SysUtils,
  ToolsAPI,
  dpcc.Core.Completion.Contract,
  dpcc.Core.Completion.Docs,
  dpcc.Core.Completion.Templates;

type
  TDpccTemplateLogProc = reference to procedure(const AMessage: string);

  TDpccIdeTemplates = class
  private
    FStore: TDpccTemplateStore;
    FLog: TDpccTemplateLogProc;
    FNotifierIndex: Integer;
    /// <summary>Lebt, solange diese Instanz lebt; eingereihte Aufrufe halten ihn (Owner nil nach Destroy).
    /// </summary>
    FAlive: IInterface;
    procedure Log(const AMessage: string);
    procedure InstallNotifier;
  public
    constructor Create(const ALog: TDpccTemplateLogProc);
    destructor Destroy; override;
    /// <summary>Liest die Vorlagen der IDE jetzt (Hauptthread).</summary>
    procedure Load;
    /// <summary>Lesen in den Hauptthread einreihen (aus jedem Thread).</summary>
    procedure RequestLoad;
    /// <summary>Vor jedem Öffnen der Liste im Hauptthread: Einstellung übernehmen; ungelesen das Lesen einreihen.
    /// </summary>
    procedure Prepare(AActive: Boolean);
    /// <summary>Setzt die Vorlage von AItem über die IDE an der Cursorstelle von AView ein (Hauptthread). False, wenn
    /// die IDE sie nicht kennt oder nicht einsetzt.</summary>
    function Insert(const AView: IOTAEditView; const AItem: TDpccCompletionItem): Boolean;
    property Store: TDpccTemplateStore read FStore;
    /// <summary>Vorlagen der Sprache Delphi aus der IDE (Hauptthread); leer ohne Dienst.</summary>
    class function Read: TArray<TDpccCodeTemplate>; static;
  end;

  /// <summary>Doku zu Vorlagen aus dem Eintrag selbst, sonst von AInner (Serverquelle; darf nil sein).</summary>
  TDpccTemplateDescriber = class(TInterfacedObject, IDpccCompletionDescriber)
  private
    FInner: IDpccCompletionDescriber;
  public
    constructor Create(const AInner: IDpccCompletionDescriber);
    function Describe(const AItem: TDpccCompletionItem; AMaxOverloads: Integer;
      const ACallback: TDpccDescribeCallback): Boolean;
  end;

implementation

uses
  CodeTemplateAPI,
  dpcc.Core.Diagnostics.Guard,
  dpcc.Core.Diagnostics.MainThread,
  dpcc.Core.Hover.Contract;

type
  TAlive = class(TInterfacedObject)
  public
    Owner: TDpccIdeTemplates;
    /// <summary>Lesen ist schon eingereiht.</summary>
    Queued: Boolean;
  end;

  TChangeNotifier = class(TInterfacedObject, IOTATemplateChangeNotifier)
  private
    FAlive: IInterface;
  public
    constructor Create(const AAlive: IInterface);
    procedure ChangeNotification(AType: TOTATemplateNotificationType; const ATemplate: IOTACodeTemplate);
  end;

function ContextOf(AKind: TOTATemplateKind): string;
begin
  case AKind of
    skMethodBody: Result := 'methodbody';
    skMemberDecl: Result := 'memberdecl';
    skTypeDecl: Result := 'typedecl';
    skDecl: Result := 'decl';
    skMethodDecl: Result := 'methoddecl';
  else
    Result := '';
  end;
end;

function Services(out AServices: IOTACodeTemplateServices): Boolean;
begin
  Result := Assigned(BorlandIDEServices) and Supports(BorlandIDEServices, IOTACodeTemplateServices, AServices);
end;

function IsDelphi(const ATemplate: IOTACodeTemplate): Boolean;
begin
  Result := (ATemplate <> nil) and SameText(ATemplate.Language, sTemplateLanguageDelphi);
end;

function CopyOf(const ATemplate: IOTACodeTemplate): TDpccCodeTemplate;
var
  mIndex: Integer;
  mSource: IOTACodeTemplatePoint;
  mPoint: TDpccTemplatePoint;
begin
  Result := Default(TDpccCodeTemplate);
  Result.Name := ATemplate.Shortcut;
  Result.Description := ATemplate.Description;
  Result.Code := ATemplate.Code;
  Result.Delimiter := ATemplate.Delimiter;
  Result.Context := ContextOf(ATemplate.Kind);
  Result.FileName := ATemplate.FileName;
  Result.HasScript := ATemplate.ScriptCount > 0;
  for mIndex := 0 to ATemplate.PointsCount - 1 do
  begin
    mSource := ATemplate.Points[mIndex];
    if mSource = nil then
    begin
      Continue;
    end;
    mPoint := Default(TDpccTemplatePoint);
    mPoint.Name := mSource.ID;
    mPoint.Text := mSource.Value;
    mPoint.Hint := mSource.ToolTip;
    mPoint.Editable := mSource.Editable;
    Result.HasScript := Result.HasScript or (mSource.ScriptCount > 0);
    Result.Points := Result.Points + [mPoint];
  end;
end;

{ TChangeNotifier }

constructor TChangeNotifier.Create(const AAlive: IInterface);
begin
  inherited Create;
  FAlive := AAlive;
end;

procedure TChangeNotifier.ChangeNotification(AType: TOTATemplateNotificationType;
  const ATemplate: IOTACodeTemplate);
var
  mAlive: TAlive;
begin
  mAlive := FAlive as TAlive;
  if mAlive.Owner <> nil then
  begin
    mAlive.Owner.Store.Invalidate;
    mAlive.Owner.RequestLoad;
  end;
end;

{ TDpccIdeTemplates }

constructor TDpccIdeTemplates.Create(const ALog: TDpccTemplateLogProc);
var
  mAlive: TAlive;
  mRef: IInterface;
begin
  inherited Create;
  FLog := ALog;
  FNotifierIndex := -1;
  FStore := TDpccTemplateStore.Create;
  mAlive := TAlive.Create;
  mAlive.Owner := Self;
  FAlive := mAlive;
  mRef := FAlive;
  // Aus einem Arbeiter-Thread der Quelle: nur über den Merker, nie über Self.
  FStore.OnNeeded :=
    procedure
    var
      mOwner: TDpccIdeTemplates;
    begin
      mOwner := (mRef as TAlive).Owner;
      if mOwner <> nil then
      begin
        mOwner.RequestLoad;
      end;
    end;
  // Erst nach dem Start einreihen: Beim Laden des Packages hat die IDE ihre Vorlagen womöglich noch nicht gelesen.
  RequestLoad;
end;

destructor TDpccIdeTemplates.Destroy;
var
  mServices: IOTACodeTemplateServices;
begin
  (FAlive as TAlive).Owner := nil;
  if (FNotifierIndex >= 0) and Services(mServices) then
  begin
    try
      mServices.RemoveNotifier(FNotifierIndex);
    except
      on E: Exception do
      begin
        Log('Vorlagen: Abmelden fehlgeschlagen: ' + E.Message);
      end;
    end;
  end;
  FNotifierIndex := -1;
  FStore.OnNeeded := nil;
  FStore.Free;
  inherited;
end;

procedure TDpccIdeTemplates.Log(const AMessage: string);
begin
  if Assigned(FLog) then
  begin
    FLog(AMessage);
  end;
end;

procedure TDpccIdeTemplates.InstallNotifier;
var
  mServices: IOTACodeTemplateServices;
begin
  if (FNotifierIndex >= 0) or not Services(mServices) then
  begin
    Exit;
  end;
  FNotifierIndex := mServices.AddNotifier(TChangeNotifier.Create(FAlive));
end;

class function TDpccIdeTemplates.Read: TArray<TDpccCodeTemplate>;
var
  mServices: IOTACodeTemplateServices;
  mIndex: Integer;
  mTemplate: IOTACodeTemplate;
begin
  Result := nil;
  if not Services(mServices) then
  begin
    Exit;
  end;
  for mIndex := 0 to mServices.CodeObjectCount - 1 do
  begin
    mTemplate := mServices.CodeObjects[mIndex];
    if IsDelphi(mTemplate) then
    begin
      Result := Result + [CopyOf(mTemplate)];
    end;
  end;
end;

procedure TDpccIdeTemplates.Load;
var
  mTemplates: TArray<TDpccCodeTemplate>;
  mTemplate: TDpccCodeTemplate;
  mOffered: Integer;
begin
  try
    InstallNotifier;
    mTemplates := Read;
  except
    on E: Exception do
    begin
      Log('Vorlagen der IDE nicht gelesen: ' + E.Message);
      Exit;
    end;
  end;
  // Ohne Vorlagen ist die IDE womöglich noch nicht so weit: beim nächsten Bedarf neu lesen.
  if mTemplates = nil then
  begin
    Log('Vorlagen der IDE: keine gefunden');
    Exit;
  end;
  FStore.Assign(mTemplates);
  mOffered := 0;
  for mTemplate in mTemplates do
  begin
    if TDpccCodeTemplates.PlaceOfContext(mTemplate.Context) <> TDpccTemplatePlace.None then
    begin
      Inc(mOffered);
    end;
  end;
  Log(Format('Vorlagen der IDE gelesen: %d (Delphi), davon %d mit Kontext', [Length(mTemplates), mOffered]));
end;

procedure TDpccIdeTemplates.RequestLoad;
var
  mAlive: IInterface;
  mState: TAlive;
begin
  mAlive := FAlive;
  mState := mAlive as TAlive;
  if mState.Queued then
  begin
    Exit;
  end;
  mState.Queued := True;
  TDpccMainThread.ForceQueue(TDpccFeature.Completion,
    procedure
    var
      mOwner: TDpccIdeTemplates;
    begin
      (mAlive as TAlive).Queued := False;
      mOwner := (mAlive as TAlive).Owner;
      if mOwner <> nil then
      begin
        mOwner.Load;
      end;
    end);
end;

procedure TDpccIdeTemplates.Prepare(AActive: Boolean);
begin
  FStore.Active := AActive;
  if AActive and not FStore.Loaded then
  begin
    RequestLoad;
  end;
end;

function TDpccIdeTemplates.Insert(const AView: IOTAEditView; const AItem: TDpccCompletionItem): Boolean;
var
  mServices: IOTACodeTemplateServices;
  mIndex, mFound: Integer;
  mTemplate: IOTACodeTemplate;
begin
  Result := False;
  if (AView = nil) or (AItem.CodeTemplate = '') or not Services(mServices) then
  begin
    Exit;
  end;
  // Die Liste der IDE kann sich seit dem Lesen geändert haben: nach Kürzel und Datei suchen, nicht nach Index.
  mFound := -1;
  for mIndex := 0 to mServices.CodeObjectCount - 1 do
  begin
    mTemplate := mServices.CodeObjects[mIndex];
    if IsDelphi(mTemplate) and SameText(Trim(mTemplate.Shortcut), AItem.CodeTemplate) then
    begin
      if SameText(mTemplate.FileName, AItem.TemplateFile) then
      begin
        mFound := mIndex;
        Break;
      end;
      if mFound < 0 then
      begin
        mFound := mIndex;
      end;
    end;
  end;
  if mFound < 0 then
  begin
    Log('Vorlage nicht mehr in der IDE: ' + AItem.CodeTemplate);
    Exit;
  end;
  try
    Result := mServices.InsertCode(mFound, AView, False);
  except
    on E: EExternal do
    begin
      raise;
    end;
    on E: Exception do
    begin
      Log('Vorlage über die IDE nicht eingesetzt: ' + E.Message);
      Result := False;
    end;
  end;
  Log(Format('Vorlage %s über die IDE eingesetzt: %s', [AItem.CodeTemplate, BoolToStr(Result, True)]));
end;

{ TDpccTemplateDescriber }

constructor TDpccTemplateDescriber.Create(const AInner: IDpccCompletionDescriber);
begin
  inherited Create;
  FInner := AInner;
end;

function TDpccTemplateDescriber.Describe(const AItem: TDpccCompletionItem; AMaxOverloads: Integer;
  const ACallback: TDpccDescribeCallback): Boolean;
var
  mHover: TDpccHoverData;
begin
  if AItem.CodeTemplate = '' then
  begin
    Result := (FInner <> nil) and FInner.Describe(AItem, AMaxOverloads, ACallback);
    Exit;
  end;
  Result := AItem.Documentation <> '';
  if not Result then
  begin
    Exit;
  end;
  mHover := Default(TDpccHoverData);
  mHover.Declaration := AItem.Documentation;
  // Wie die Serverquelle: Antwort im Hauptthread nach dem Aufruf.
  TDpccMainThread.ForceQueue(TDpccFeature.Completion,
    procedure
    begin
      ACallback(mHover, nil);
    end);
end;

end.
