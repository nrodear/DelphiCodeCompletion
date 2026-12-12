unit dpcc.Common.Lsp.WorkDoneProgress;

// Fortschrittsanzeige über window/workDoneProgress/create und $/progress.
// Die Antwort des Clients auf create wird nicht ausgewertet; Clients ohne
// Unterstützung ignorieren die Nachrichten. Zwischenstände werden auf
// höchstens fünf je Sekunde gedrosselt. Threadsicher, solange der
// Transport es ist.
//
// TLspProgressGate (E1.3, Client-Profil): Transport-Hülle, die create und das
// $/progress zu diesem Token nur durchlässt, wenn der Client Fortschritt
// annimmt (window.workDoneProgress, oder Profil RadStudio/DpccPlugin). Sonst
// gehen Anfang und Ende ins Protokoll. $/progress zu Teilergebnissen
// (partialResultToken des Clients) und alle übrigen Nachrichten gehen
// unverändert durch.

interface

uses
  System.SysUtils,
  System.Diagnostics,
  System.JSON,
  System.Generics.Collections,
  dpcc.Common.JsonRpc.Contract,
  dpcc.Common.Index.Contract;

type
  TLspWorkDoneProgress = class
  private
    FTransport: IJsonRpcTransport;
    FToken: string;
    FLock: TObject;
    FLastReport: TStopwatch;
    FActive: Boolean;
    FPercent: Integer;
    procedure SendProgress(const AKind, ATitleOrMessage: string; APercent: Integer);
  public
    const cMinReportIntervalMs = 200;
    const cCreateMethod = 'window/workDoneProgress/create';
    const cProgressMethod = '$/progress';
    constructor Create(const ATransport: IJsonRpcTransport; const AToken: string);
    destructor Destroy; override;
    procedure Start(const ATitle: string);
    /// <summary>APercent &lt; 0: ohne Prozentangabe.</summary>
    procedure Report(const AMessage: string; APercent: Integer);
    procedure Finish(const AMessage: string);
    /// <summary>Adapter für den Symbolindex.</summary>
    function AsIndexProgress: TIndexProgressEvent;
    property Active: Boolean read FActive;
    /// <summary>Zuletzt gemeldeter Fortschritt, auch wenn die Meldung gedrosselt wurde (#647); -1 ohne.</summary>
    property Percent: Integer read FPercent;
  end;

  /// <summary>Hülle um den Transport zum Client (E1.3): window/workDoneProgress/create und das $/progress zu diesem
  /// Token nur, wenn AAllowed beim create gilt; sonst Anfang und Ende über ALog ins Protokoll.</summary>
  TLspProgressGate = class(TInterfacedObject, IJsonRpcTransport)
  private
    FInner: IJsonRpcTransport;
    FAllowed: TFunc<Boolean>;
    FLog: TProc<string>;
    FLock: TObject;
    /// <summary>Token (JSON-Text), deren create zurückgehalten wurde.</summary>
    FHeld: TDictionary<string, Boolean>;
    /// <summary>True, wenn AMessage ($/progress) zu einem zurückgehaltenen Token gehört; merkt dessen Ende.</summary>
    function Held(const AMessage: TJSONObject): Boolean;
    procedure Log(const AText: string);
  public
    /// <summary>AAllowed: Der Client nimmt Fortschritt an (gefragt bei jedem create); ALog darf nil sein.</summary>
    constructor Create(const AInner: IJsonRpcTransport; const AAllowed: TFunc<Boolean>; const ALog: TProc<string>);
    destructor Destroy; override;
    function ReadMessage: TJSONObject;
    procedure WriteMessage(const AMessage: TJSONObject);
  end;

implementation

uses
  dpcc.Common.JsonRpc.Messages;

{ TLspWorkDoneProgress }

constructor TLspWorkDoneProgress.Create(const ATransport: IJsonRpcTransport; const AToken: string);
begin
  inherited Create;
  FTransport := ATransport;
  FToken := AToken;
  FLock := TObject.Create;
end;

destructor TLspWorkDoneProgress.Destroy;
begin
  FLock.Free;
  inherited;
end;

procedure TLspWorkDoneProgress.SendProgress(const AKind, ATitleOrMessage: string; APercent: Integer);
var
  mValue, mParams: TJSONObject;
  mNotification: TJSONObject;
begin
  mValue := TJSONObject.Create;
  mValue.AddPair('kind', AKind);
  if AKind = 'begin' then
  begin
    mValue.AddPair('title', ATitleOrMessage);
    mValue.AddPair('cancellable', TJSONBool.Create(False));
  end
  else if ATitleOrMessage <> '' then
  begin
    mValue.AddPair('message', ATitleOrMessage);
  end;
  if (AKind <> 'end') and (APercent >= 0) then
  begin
    mValue.AddPair('percentage', TJSONNumber.Create(APercent));
  end;
  mParams := TJSONObject.Create;
  mParams.AddPair('token', FToken);
  mParams.AddPair('value', mValue);
  mNotification := TJsonRpcMessages.Notification(cProgressMethod, mParams);
  try
    FTransport.WriteMessage(mNotification);
  finally
    mNotification.Free;
  end;
end;

procedure TLspWorkDoneProgress.Start(const ATitle: string);
var
  mRequest, mParams: TJSONObject;
begin
  TMonitor.Enter(FLock);
  try
    mParams := TJSONObject.Create;
    mParams.AddPair('token', FToken);
    mRequest := TJSONObject.Create;
    try
      mRequest.AddPair('jsonrpc', '2.0');
      mRequest.AddPair('id', 'dpcc/' + FToken);
      mRequest.AddPair('method', cCreateMethod);
      mRequest.AddPair('params', mParams);
      FTransport.WriteMessage(mRequest);
    finally
      mRequest.Free;
    end;
    SendProgress('begin', ATitle, 0);
    FActive := True;
    FPercent := 0;
    FLastReport := TStopwatch.StartNew;
  finally
    TMonitor.Exit(FLock);
  end;
end;

procedure TLspWorkDoneProgress.Report(const AMessage: string; APercent: Integer);
begin
  TMonitor.Enter(FLock);
  try
    if FActive and (APercent >= 0) then
    begin
      FPercent := APercent;
    end;
    if not FActive or (FLastReport.ElapsedMilliseconds < cMinReportIntervalMs) then
    begin
      Exit;
    end;
    SendProgress('report', AMessage, APercent);
    FLastReport := TStopwatch.StartNew;
  finally
    TMonitor.Exit(FLock);
  end;
end;

procedure TLspWorkDoneProgress.Finish(const AMessage: string);
begin
  TMonitor.Enter(FLock);
  try
    if not FActive then
    begin
      Exit;
    end;
    SendProgress('end', AMessage, -1);
    FActive := False;
  finally
    TMonitor.Exit(FLock);
  end;
end;

function TLspWorkDoneProgress.AsIndexProgress: TIndexProgressEvent;
begin
  Result :=
    procedure(AKind: TIndexProgressKind; const AMessage: string; APercent: Integer)
    var
      Name: string;
    begin
      case AKind of
        TIndexProgressKind.Started:
          Start(AMessage);
        TIndexProgressKind.Report:
          begin
            // Nur den Dateinamen zeigen.
            Name := AMessage;
            if LastDelimiter('\/', Name) > 0 then
            begin
              Name := Copy(Name, LastDelimiter('\/', Name) + 1, MaxInt);
            end;
            Report(Name, APercent);
          end;
        TIndexProgressKind.Finished:
          Finish(AMessage);
      end;
    end;
end;

{ TLspProgressGate }

/// <summary>Token einer Nachricht (params.token als JSON-Text); '' ohne.</summary>
function TokenOf(const AMessage: TJSONObject): string;
var
  mToken: TJSONValue;
begin
  Result := '';
  mToken := AMessage.FindValue('params.token');
  if mToken <> nil then
  begin
    Result := mToken.ToJSON;
  end;
end;

constructor TLspProgressGate.Create(const AInner: IJsonRpcTransport; const AAllowed: TFunc<Boolean>;
  const ALog: TProc<string>);
begin
  inherited Create;
  FInner := AInner;
  FAllowed := AAllowed;
  FLog := ALog;
  FLock := TObject.Create;
  FHeld := TDictionary<string, Boolean>.Create;
end;

destructor TLspProgressGate.Destroy;
begin
  FHeld.Free;
  FLock.Free;
  FInner := nil;
  inherited;
end;

function TLspProgressGate.ReadMessage: TJSONObject;
begin
  Result := FInner.ReadMessage;
end;

procedure TLspProgressGate.Log(const AText: string);
begin
  if Assigned(FLog) then
  begin
    FLog(AText);
  end;
end;

function TLspProgressGate.Held(const AMessage: TJSONObject): Boolean;
var
  mToken, mKind: string;
begin
  mToken := TokenOf(AMessage);
  mKind := '';
  TMonitor.Enter(FLock);
  try
    Result := FHeld.ContainsKey(mToken);
    if Result then
    begin
      mKind := AMessage.GetValue<string>('params.value.kind', '');
      if mKind = 'end' then
      begin
        FHeld.Remove(mToken);
      end;
    end;
  finally
    TMonitor.Exit(FLock);
  end;
  if not Result then
  begin
    Exit;
  end;
  // Zwischenstände nicht: Sie kämen bis zu fünfmal je Sekunde.
  if mKind = 'begin' then
  begin
    Log('Fortschritt (nicht an den Client, ohne window.workDoneProgress): ' +
      AMessage.GetValue<string>('params.value.title', ''));
  end
  else if mKind = 'end' then
  begin
    Log('Fortschritt beendet (nicht an den Client): ' + AMessage.GetValue<string>('params.value.message', ''));
  end;
end;

procedure TLspProgressGate.WriteMessage(const AMessage: TJSONObject);
var
  mMethod: string;
begin
  mMethod := AMessage.GetValue<string>('method', '');
  if (mMethod = TLspWorkDoneProgress.cCreateMethod) and not (Assigned(FAllowed) and FAllowed()) then
  begin
    TMonitor.Enter(FLock);
    try
      FHeld.AddOrSetValue(TokenOf(AMessage), True);
    finally
      TMonitor.Exit(FLock);
    end;
    Exit;
  end;
  if (mMethod = TLspWorkDoneProgress.cProgressMethod) and Held(AMessage) then
  begin
    Exit;
  end;
  FInner.WriteMessage(AMessage);
end;

end.
