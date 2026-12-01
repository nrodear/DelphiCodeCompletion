unit dpcc.IDE.Completion.Docs;

// Doku zum gewählten Eintrag neben der Liste (P1), nur in der Betriebsart Plugin und nur mit der Einstellung
// „Doku zum gewählten Eintrag neben der Liste zeigen“ (CompletionDocs, wirkt ohne Neustart):
//   - Die Liste meldet jede Änderung (OnListChanged: gezeigt, Auswahl bewegt, leer, zu). Ein anderer Eintrag startet
//     die Wartezeit TDpccDocRequests.cDelayMs neu; schnelles Blättern lädt deshalb nichts. Der Bereich bleibt dabei
//     mit dem bisherigen Inhalt stehen und wechselt erst, wenn der neue da ist (kein Flackern).
//   - Nach der Wartezeit fragt die Serverquelle im Hintergrund (IDpccCompletionDescriber.Describe:
//     textDocument/hover am Fundort wie der dpcc-Tooltip); der Hauptthread wartet nie. Überholte Antworten verwirft
//     TDpccDocRequests (Generation) und die Quelle selbst.
//   - Ohne Fundort, ohne Antwort oder ohne Inhalt über die Zeile hinaus bleibt der Bereich weg.
//   - Leerer Zustand, Liste zu, Einstellung aus: Bereich weg, laufende Antworten verworfen.
// Das Fenster (dpcc.UI.Completion.DocTip) nimmt nie den Fokus; die Tasten der Liste bleiben unverändert.

interface

uses
  System.SysUtils,
  System.Types,
  Vcl.ExtCtrls,
  dpcc.Core.Completion.Contract,
  dpcc.Core.Completion.Controller,
  dpcc.Core.Completion.Docs,
  dpcc.Core.Completion.Internals.Async,
  dpcc.Core.Hover.Contract,
  dpcc.UI.Completion.Popup,
  dpcc.UI.Completion.DocTip;

type
  TDpccDocsLog = reference to procedure(const AMessage: string);

  TDpccEditorCompletionDocs = class
  private const
    cTickMs = 50;
  private
    FPopup: TDpccCompletionPopup;
    FController: TDpccCompletionController;
    FDescriber: IDpccCompletionDescriber;
    FTip: TDpccCompletionDocTip;
    FTimer: TTimer;
    FRequests: TDpccDocRequests;
    FItem: TDpccCompletionItem;
    FAlive: TDpccAliveToken;
    FAliveRef: IInterface;
    FLog: TDpccDocsLog;
    FEnabled: TFunc<Boolean>;
    procedure TimerTick(Sender: TObject);
    procedure Arrived(AGeneration: Integer; const AItem: TDpccCompletionItem; const AHover: TDpccHoverData;
      const AOverloads: TArray<string>);
    function IsEnabled: Boolean;
  public
    /// <summary>ADescriber: die Serverquelle (nil: kein Bereich); AEnabled: Einstellung gerade an?</summary>
    constructor Create(APopup: TDpccCompletionPopup; AController: TDpccCompletionController;
      const ADescriber: IDpccCompletionDescriber; const AEnabled: TFunc<Boolean>; const ALog: TDpccDocsLog);
    destructor Destroy; override;
    /// <summary>Vom Popup nach jeder Änderung der Liste.</summary>
    procedure ListChanged;
    /// <summary>Bereich weg, laufende Antworten verwerfen.</summary>
    procedure Hide;
    property Tip: TDpccCompletionDocTip read FTip;
  end;

implementation

uses
  Winapi.Windows;

/// <summary>Lage der Liste in Bildschirmkoordinaten.</summary>
function ListRect(APopup: TDpccCompletionPopup): TRect;
begin
  if not GetWindowRect(APopup.Handle, Result) then
  begin
    Result := APopup.BoundsRect;
  end;
end;

{ TDpccEditorCompletionDocs }

constructor TDpccEditorCompletionDocs.Create(APopup: TDpccCompletionPopup; AController: TDpccCompletionController;
  const ADescriber: IDpccCompletionDescriber; const AEnabled: TFunc<Boolean>; const ALog: TDpccDocsLog);
begin
  inherited Create;
  FPopup := APopup;
  FController := AController;
  FDescriber := ADescriber;
  FEnabled := AEnabled;
  FLog := ALog;
  FAlive := TDpccAliveToken.Create;
  FAlive.Alive := True;
  FAliveRef := FAlive;
  FRequests := TDpccDocRequests.Create;
  FTip := TDpccCompletionDocTip.Create(nil);
  FTimer := TTimer.Create(nil);
  FTimer.Enabled := False;
  FTimer.Interval := cTickMs;
  FTimer.OnTimer := TimerTick;
end;

destructor TDpccEditorCompletionDocs.Destroy;
begin
  FAlive.Alive := False;
  FTimer.Free;
  FTip.Free;
  FRequests.Free;
  FDescriber := nil;
  FAliveRef := nil;
  inherited;
end;

function TDpccEditorCompletionDocs.IsEnabled: Boolean;
begin
  Result := (FDescriber <> nil) and (not Assigned(FEnabled) or FEnabled());
end;

procedure TDpccEditorCompletionDocs.Hide;
begin
  FTimer.Enabled := False;
  FRequests.Clear;
  FTip.HidePopup;
end;

procedure TDpccEditorCompletionDocs.ListChanged;
var
  mItem: TDpccCompletionItem;
begin
  if not IsEnabled or not FPopup.IsShown or not FController.SelectedItem(mItem) then
  begin
    Hide;
    Exit;
  end;
  if FRequests.Select(TDpccDocRequests.KeyOf(mItem), GetTickCount64) then
  begin
    FItem := mItem;
    FTimer.Enabled := True;
  end;
  // Die Liste kann beim Filtern breiter werden oder springen: Der Bereich folgt ihr.
  FTip.FollowList(ListRect(FPopup));
end;

procedure TDpccEditorCompletionDocs.TimerTick(Sender: TObject);
var
  mGeneration: Integer;
  mItem: TDpccCompletionItem;
  mOwner: TDpccEditorCompletionDocs;
  mAlive: TDpccAliveToken;
  mAliveRef: IInterface;
begin
  if not FRequests.Pending then
  begin
    FTimer.Enabled := False;
    Exit;
  end;
  if not FRequests.Due(GetTickCount64, mGeneration) then
  begin
    Exit;
  end;
  FTimer.Enabled := False;
  if not IsEnabled or not FPopup.IsShown then
  begin
    Hide;
    Exit;
  end;
  mItem := FItem;
  mOwner := Self;
  mAlive := FAlive;
  mAliveRef := FAliveRef;
  if not FDescriber.Describe(mItem, TDpccCompletionDoc.cMaxOverloads,
    procedure(const AHover: TDpccHoverData; const AOverloads: TArray<string>)
    begin
      if mAlive.Alive and (mAliveRef <> nil) then
      begin
        mOwner.Arrived(mGeneration, mItem, AHover, AOverloads);
      end;
    end) then
  begin
    // Ohne Fundort (Schlüsselwort, Vorlage …) oder ohne Sitzung: nichts zu zeigen.
    FTip.HidePopup;
  end;
end;

procedure TDpccEditorCompletionDocs.Arrived(AGeneration: Integer; const AItem: TDpccCompletionItem;
  const AHover: TDpccHoverData; const AOverloads: TArray<string>);
var
  mDoc: TDpccCompletionDoc;
begin
  if not FRequests.Current(AGeneration) or not IsEnabled or not FPopup.IsShown then
  begin
    Exit;
  end;
  mDoc := TDpccCompletionDoc.Build(AItem, AHover, AOverloads, FPopup.SelectedRowCut);
  if not FTip.ShowDoc(mDoc, ListRect(FPopup)) and Assigned(FLog) and not mDoc.IsEmpty then
  begin
    FLog('Doku zum Eintrag: kein Platz neben der Liste');
  end;
end;

end.
