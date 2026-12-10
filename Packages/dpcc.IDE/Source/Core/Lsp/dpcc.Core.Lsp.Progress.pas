unit dpcc.Core.Lsp.Progress;

// Index des Servers im Plugin (#492):
// - TLspProgress: verfolgt $/progress des Servers (begin/report/end) aus dem
//   Lese-Thread; Text liefert dem Hauptthread den aktuellen Stand, z. B.
//   "Index 45 %". Mehrere laufende Vorgänge: der zuletzt gemeldete zählt.
// - IndexingText: Text für die Statusleiste des Editors, solange der Server
//   indiziert ("dpcc indiziert … (45 %)"); die Vervollständigung zeigt
//   dann "eingeschränkt".
// - OnChanged (#591): nach jeder $/progress-Nachricht, im Lese-Thread; das
//   dpcc-Statusfeld aktualisiert so die Zeile „Index“ ohne Abfrage.

interface

uses
  System.SysUtils,
  System.JSON,
  System.SyncObjs,
  System.Generics.Collections;

type
  ILspProgress = interface
    ['{4E7D2B8A-91C3-4F65-B0D2-7A3E5C9F1B24}']
    /// <summary>params einer $/progress-Nachricht übernehmen (Lese-Thread).</summary>
    procedure Handle(const AParams: TJSONValue);
    /// <summary>Kurzer Stand ("Index 45 %"); '' ohne laufenden Vorgang.</summary>
    function Text: string;
    /// <summary>Statusleiste: "dpcc indiziert … (45 %)"; '' ohne laufenden Vorgang.</summary>
    function IndexingText: string;
    /// <summary>Fortschritt in Prozent (-1 = unbekannt) und ob ein Vorgang läuft.</summary>
    function Active(out APercent: Integer): Boolean;
    /// <summary>Beobachter für Änderungen; läuft im Lese-Thread.</summary>
    procedure SetOnChanged(const AProc: TProc);
  end;

  TLspProgress = class(TInterfacedObject, ILspProgress)
  private type
    TEntry = record
      Title: string;
      Percent: Integer;
    end;
  private
    FLock: TCriticalSection;
    FRunning: TDictionary<string, TEntry>;
    FLast: string;
    FOnChanged: TProc;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Handle(const AParams: TJSONValue);
    function Text: string;
    function IndexingText: string;
    function Active(out APercent: Integer): Boolean;
    procedure SetOnChanged(const AProc: TProc);
    /// <summary>Wie IndexingText aus Prozent (-1 = unbekannt); '' wenn nicht AActive.</summary>
    class function IndexingTextOf(AActive: Boolean; APercent: Integer): string; static;
  end;

implementation

uses
  System.DateUtils,
  dpcc.Core.Localization.Language;

{$SCOPEDENUMS ON}

type
  /// <summary>Benutzertexte dieser Unit (#1458).</summary>
  TProgressText = (DpccIsIndexing, DpccIsIndexing2, FiguresNotAvailableServerNot, UnitsDeclarations, InMemory,
    OfText, UsagesOfUnitsOffloaded, OnDisk, LastUpdate, IndexDeletedItIsBeing, IndexDeletedCachesFreedIt,
    DpccIndexUnitsSymbolsIn, LastRunMsReadFrom);
{$SCOPEDENUMS OFF}

const
  cTexts: array[TDpccLanguage, TProgressText] of string = (
    ('dpcc indiziert … (%d %%)',
     'dpcc indiziert …',
     'Kennzahlen nicht verfügbar (Server läuft nicht).',
     'Units: %d · Deklarationen: %d',
     'Im Speicher: ',
     ' von ',
     ' (Verwendungen von %d Units ausgelagert)',
     'Auf der Platte: ',
     'Letzte Aktualisierung: ',
     'Index gelöscht; er wird neu aufgebaut.',
     'Index gelöscht: %d Caches, %s frei; er wird neu aufgebaut.',
     'dpcc-Index: %d Units, %d Symbole, %s im Speicher, %s auf der Platte',
     '    %s: letzter Lauf %d ms, %d gelesen, %d aus dem Cache, %d fehlen, Cache %s'),
    ('dpcc is indexing … (%d %%)',
     'dpcc is indexing …',
     'Figures not available (server not running).',
     'Units: %d · declarations: %d',
     'In memory: ',
     ' of ',
     ' (usages of %d units offloaded)',
     'On disk: ',
     'Last update: ',
     'Index deleted; it is being rebuilt.',
     'Index deleted: %d caches, %s freed; it is being rebuilt.',
     'dpcc index: %d units, %d symbols, %s in memory, %s on disk',
     '    %s: last run %d ms, %d read, %d from the cache, %d missing, cache %s'));

/// <summary>Text AId in der Sprache der Oberfläche.</summary>
function UiText(AId: TProgressText): string;
begin
  Result := cTexts[TDpccTextLanguage.Current, AId];
end;

{ TLspProgress }

constructor TLspProgress.Create;
begin
  inherited Create;
  FLock := TCriticalSection.Create;
  FRunning := TDictionary<string, TEntry>.Create;
end;

destructor TLspProgress.Destroy;
begin
  FRunning.Free;
  FLock.Free;
  inherited;
end;

procedure TLspProgress.Handle(const AParams: TJSONValue);
var
  mToken, mKind: string;
  mValue: TJSONValue;
  mEntry: TEntry;
  mChanged: TProc;
begin
  if not (AParams is TJSONObject) then
  begin
    Exit;
  end;
  mToken := TJSONObject(AParams).GetValue<string>('token', '');
  mValue := TJSONObject(AParams).GetValue('value');
  if not (mValue is TJSONObject) then
  begin
    Exit;
  end;
  mKind := TJSONObject(mValue).GetValue<string>('kind', '');
  FLock.Enter;
  try
    mChanged := FOnChanged;
    if mKind = 'end' then
    begin
      FRunning.Remove(mToken);
      if FLast = mToken then
      begin
        FLast := '';
      end;
    end
    else
    begin
      if not FRunning.TryGetValue(mToken, mEntry) then
      begin
        mEntry.Title := '';
        mEntry.Percent := -1;
      end;
      if TJSONObject(mValue).GetValue('title') <> nil then
      begin
        mEntry.Title := TJSONObject(mValue).GetValue<string>('title', '');
      end;
      if TJSONObject(mValue).GetValue('percentage') <> nil then
      begin
        mEntry.Percent := TJSONObject(mValue).GetValue<Integer>('percentage', -1);
      end;
      FRunning.AddOrSetValue(mToken, mEntry);
      FLast := mToken;
    end;
  finally
    FLock.Leave;
  end;
  if Assigned(mChanged) then
  begin
    mChanged();
  end;
end;

procedure TLspProgress.SetOnChanged(const AProc: TProc);
begin
  FLock.Enter;
  try
    FOnChanged := AProc;
  finally
    FLock.Leave;
  end;
end;

function TLspProgress.Active(out APercent: Integer): Boolean;
var
  mEntry: TEntry;
  mKey: string;
begin
  APercent := -1;
  FLock.Enter;
  try
    mKey := FLast;
    Result := (mKey <> '') and FRunning.TryGetValue(mKey, mEntry);
    if not Result then
    begin
      for mKey in FRunning.Keys do
      begin
        Result := FRunning.TryGetValue(mKey, mEntry);
        Break;
      end;
    end;
    if Result then
    begin
      APercent := mEntry.Percent;
    end;
  finally
    FLock.Leave;
  end;
end;

function TLspProgress.Text: string;
var
  mEntry: TEntry;
  mKey, mCandidate: string;
begin
  FLock.Enter;
  try
    Result := '';
    mKey := FLast;
    if (mKey = '') or not FRunning.ContainsKey(mKey) then
    begin
      mKey := '';
      for mCandidate in FRunning.Keys do
      begin
        mKey := mCandidate;
        Break;
      end;
    end;
    if (mKey = '') or not FRunning.TryGetValue(mKey, mEntry) then
    begin
      Exit;
    end;
    Result := mEntry.Title;
    if Result = '' then
    begin
      Result := '…';
    end;
    if mEntry.Percent >= 0 then
    begin
      Result := Format('%s %d %%', [Result, mEntry.Percent]);
    end;
  finally
    FLock.Leave;
  end;
end;

class function TLspProgress.IndexingTextOf(AActive: Boolean; APercent: Integer): string;
begin
  if not AActive then
  begin
    Result := '';
  end
  else if APercent >= 0 then
  begin
    Result := Format(UiText(TProgressText.DpccIsIndexing), [APercent]);
  end
  else
  begin
    Result := UiText(TProgressText.DpccIsIndexing2);
  end;
end;

function TLspProgress.IndexingText: string;
var
  mEntry: TEntry;
  mKey: string;
  mActive: Boolean;
begin
  FLock.Enter;
  try
    mKey := FLast;
    mActive := (mKey <> '') and FRunning.TryGetValue(mKey, mEntry);
    if not mActive then
    begin
      for mKey in FRunning.Keys do
      begin
        mActive := FRunning.TryGetValue(mKey, mEntry);
        Break;
      end;
    end;
  finally
    FLock.Leave;
  end;
  if mActive then
  begin
    Result := IndexingTextOf(True, mEntry.Percent);
  end
  else
  begin
    Result := '';
  end;
end;

initialization
  TDpccTextLanguage.AddTable('dpcc.Core.Lsp.Progress', cTexts[TDpccLanguage.German], cTexts[TDpccLanguage.English]);

end.
