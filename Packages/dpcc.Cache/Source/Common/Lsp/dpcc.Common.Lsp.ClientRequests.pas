unit dpcc.Common.Lsp.ClientRequests;

// Anfragen des Servers an den Client (E3.1: window/showMessageRequest; wiederverwendbar, etwa für
// workspace/configuration in E3.5). Send vergibt eine eigene id als Text ("dpcc/request/<n>", fällt so nie mit einer
// Zahl des Clients zusammen), meldet die Antwort beim Verteiler an (TJsonRpcDispatcher.ExpectResponse) und schreibt
// erst danach die Anfrage. Der Server wartet nie auf die Antwort: Sie kommt in der Nachrichtenschleife an den Rückruf,
// als result (nil bei null und bei einem Fehler) oder als Fehlermeldung. Scheitert das Schreiben, nimmt Send die
// Anmeldung zurück und liefert ''. Antwortet der Client nie, bleibt die Anmeldung bis zum Ende des Verteilers stehen.

interface

uses
  System.SysUtils,
  System.JSON,
  dpcc.Common.JsonRpc.Contract,
  dpcc.Common.JsonRpc.Dispatcher;

type
  /// <summary>Antwort des Clients in der Nachrichtenschleife: AResult ist result (nil bei null oder Fehler) und gehört
  /// dem Verteiler; AError ist die Meldung eines Fehlers, sonst ''.</summary>
  TLspClientResponse = reference to procedure(const AResult: TJSONValue; const AError: string);

  /// <summary>Sendet Anfragen an den Client und ordnet die Antworten über ihre id zu.</summary>
  TLspClientRequests = class
  public const
    cIdPrefix = 'dpcc/request/';
  private
    FTransport: IJsonRpcTransport;
    FDispatcher: TJsonRpcDispatcher;
    FNext: Integer;
  public
    constructor Create(const ATransport: IJsonRpcTransport; ADispatcher: TJsonRpcDispatcher);
    /// <summary>Sendet AMethod mit AParams (gehört danach Send, auch wenn nichts gesendet wird); liefert die id, ''
    /// wenn das Schreiben scheiterte. AOnResponse bekommt die Antwort einmal. Threadsicher.</summary>
    function Send(const AMethod: string; AParams: TJSONValue; const AOnResponse: TLspClientResponse): string;
    /// <summary>Anfrage als JSON-Objekt mit AParams (nil: ohne params); der Aufrufer übernimmt es.</summary>
    class function Request(const AId, AMethod: string; AParams: TJSONValue): TJSONObject; static;
    /// <summary>Teilt eine Antwort in result (nil bei null oder Fehler) und Fehlermeldung ('' ohne Fehler).</summary>
    class procedure Split(const AResponse: TJSONObject; out AResult: TJSONValue; out AError: string); static;
  end;

implementation

uses
  System.SyncObjs;

{ TLspClientRequests }

constructor TLspClientRequests.Create(const ATransport: IJsonRpcTransport; ADispatcher: TJsonRpcDispatcher);
begin
  inherited Create;
  FTransport := ATransport;
  FDispatcher := ADispatcher;
end;

class function TLspClientRequests.Request(const AId, AMethod: string; AParams: TJSONValue): TJSONObject;
begin
  Result := TJSONObject.Create;
  Result.AddPair('jsonrpc', '2.0');
  Result.AddPair('id', AId);
  Result.AddPair('method', AMethod);
  if AParams <> nil then
  begin
    Result.AddPair('params', AParams);
  end;
end;

class procedure TLspClientRequests.Split(const AResponse: TJSONObject; out AResult: TJSONValue; out AError: string);
var
  mError: TJSONValue;
begin
  AResult := nil;
  AError := '';
  mError := AResponse.GetValue('error');
  if mError <> nil then
  begin
    AError := mError.GetValue<string>('message', mError.ToJSON);
    if AError = '' then
    begin
      AError := mError.ToJSON;
    end;
    Exit;
  end;
  AResult := AResponse.GetValue('result');
  if AResult is TJSONNull then
  begin
    AResult := nil;
  end;
end;

function TLspClientRequests.Send(const AMethod: string; AParams: TJSONValue;
  const AOnResponse: TLspClientResponse): string;
var
  mId: string;
  mRequest: TJSONObject;
  mHandler: TLspClientResponse;
begin
  mId := cIdPrefix + IntToStr(TInterlocked.Increment(FNext));
  mRequest := Request(mId, AMethod, AParams);
  mHandler := AOnResponse;
  // Erst anmelden, dann schreiben: Die Antwort kann vor dem Ende von WriteMessage eintreffen.
  FDispatcher.ExpectResponse(mId,
    procedure(const AResponse: TJSONObject)
    var
      mResult: TJSONValue;
      mError: string;
    begin
      Split(AResponse, mResult, mError);
      if Assigned(mHandler) then
      begin
        mHandler(mResult, mError);
      end;
    end);
  try
    try
      FTransport.WriteMessage(mRequest);
      Result := mId;
    except
      // Transport zu (Ende des Servers): keine Antwort zu erwarten, der Aufrufer sieht ''.
      on Exception do
      begin
        FDispatcher.ForgetResponse(mId);
        Result := '';
      end;
    end;
  finally
    mRequest.Free;
  end;
end;

end.
