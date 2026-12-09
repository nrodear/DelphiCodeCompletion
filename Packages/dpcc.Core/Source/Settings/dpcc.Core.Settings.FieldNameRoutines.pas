unit dpcc.Core.Settings.FieldNameRoutines;

// Eigene Ankerstellen für Feld- und Parameternamen (completion.fieldNameRoutines in %APPDATA%\dpcc\settings.json) für
// die Auslöser des Plugins: "'" öffnet die Liste auch im Namensargument dieser Routinen (TDpccWord.InDataNameString).
// Der Server liest denselben Schlüssel selbst (dpcc.Common.Configuration.Internals.EditorOptions); jeder Eintrag geht
// hier wie dort durch TFieldNameRoutines.TryCreate, ungültige entfallen still. Auf der Optionsseite gibt es dazu
// nichts; dpcc schreibt den Wert nie.
// Current liest die Datei nur neu, wenn sich ihr Zeitstempel geändert hat, und höchstens cMaxBytes; eine
// fehlende, gesperrte, zu große oder kaputte Datei heißt: keine eigenen Routinen. Aufgerufen wird es im Hauptthread,
// bei "'" und beim Tippen in einem String. Beim Entladen des Plugins gibt der Abbau (dpcc.IDE.Completion.Register)
// den Zwischenspeicher mit Release frei, zur Sicherheit noch einmal das finalization dieser Unit.

interface

uses
  dpcc.Common.Configuration.FieldNameRoutines;

type
  TDpccFieldNameRoutinesFile = class
  public const
    /// <summary>Größere Dateien liest das Plugin für die Auslöser nicht.</summary>
    cMaxBytes = 1024 * 1024;
  public
    /// <summary>Einträge von completion.fieldNameRoutines im JSON-Text AJson (Kommentare erlaubt); nil ohne,
    /// bei kaputtem Text oder wenn der Wert keine Liste ist.</summary>
    class function FromText(const AJson: string): TArray<TFieldNameRoutine>; static;
    /// <summary>Einträge aus der globalen settings.json, zwischengespeichert nach dem Zeitstempel der Datei.</summary>
    class function Current: TArray<TFieldNameRoutine>; static;
    /// <summary>Wie Current mit AAppData als Ordner für %APPDATA% (Tests).</summary>
    class function CurrentOf(const AAppData: string): TArray<TFieldNameRoutine>; static;
    /// <summary>Hält der Zwischenspeicher einen gelesenen Stand?</summary>
    class function Cached: Boolean; static;
    /// <summary>Vergisst den Zwischenspeicher und gibt seine Einträge frei; der nächste Aufruf von Current liest neu.
    /// Beim Entladen des Plugins und im finalization der Unit.</summary>
    class procedure Release; static;
  end;

implementation

uses
  System.SysUtils,
  System.Classes,
  System.JSON,
  dpcc.Core.Settings.JsonText,
  dpcc.Core.Settings.Scopes;

type
  /// <summary>Zwischenspeicher von Current.</summary>
  TRoutinesCache = record
    FileName: string;
    Stamp: TDateTime;
    Routines: TArray<TFieldNameRoutine>;
    Valid: Boolean;
  end;

var
  GCache: TRoutinesCache;

/// <summary>Ganze Zahl in AValue; False bei anderem Typ oder Bruch.</summary>
function JsonInteger(AValue: TJSONValue; out ANumber: Integer): Boolean;
begin
  Result := (AValue is TJSONNumber) and TryStrToInt(TJSONNumber(AValue).Value, ANumber);
end;

/// <summary>Text in AValue (kein Zahlwert); False bei anderem Typ.</summary>
function JsonText(AValue: TJSONValue; out AText: string): Boolean;
begin
  AText := '';
  Result := (AValue is TJSONString) and not (AValue is TJSONNumber);
  if Result then
  begin
    AText := TJSONString(AValue).Value;
  end;
end;

/// <summary>Ein Eintrag der Liste; False bei ungültigem Eintrag.</summary>
function Entry(AValue: TJSONValue; out ARoutine: TFieldNameRoutine): Boolean;
var
  mObject: TJSONObject;
  mPart: TJSONValue;
  mName, mKind: string;
  mNameIndex, mDataSetIndex: Integer;
begin
  ARoutine := Default(TFieldNameRoutine);
  if not (AValue is TJSONObject) then
  begin
    Exit(False);
  end;
  mObject := TJSONObject(AValue);
  Result := JsonText(mObject.Values[TFieldNameRoutines.cNameKey], mName) and
    JsonInteger(mObject.Values[TFieldNameRoutines.cNameIndexKey], mNameIndex);
  if not Result then
  begin
    Exit;
  end;
  mDataSetIndex := TFieldNameRoutines.cObjectBeforeDot;
  mPart := mObject.Values[TFieldNameRoutines.cDataSetIndexKey];
  if (mPart <> nil) and not JsonInteger(mPart, mDataSetIndex) then
  begin
    Exit(False);
  end;
  mKind := '';
  mPart := mObject.Values[TFieldNameRoutines.cKindKey];
  if (mPart <> nil) and not JsonText(mPart, mKind) then
  begin
    Exit(False);
  end;
  Result := TFieldNameRoutines.TryCreate(mName, mNameIndex, mDataSetIndex, mKind, ARoutine);
end;

{ TDpccFieldNameRoutinesFile }

class function TDpccFieldNameRoutinesFile.FromText(const AJson: string): TArray<TFieldNameRoutine>;
var
  mRoot: TJSONObject;
  mCompletion, mList, mItem: TJSONValue;
  mRoutine: TFieldNameRoutine;
begin
  Result := nil;
  mRoot := TDpccJsonText.Parse(AJson);
  if mRoot = nil then
  begin
    Exit;
  end;
  try
    mCompletion := mRoot.Values['completion'];
    if not (mCompletion is TJSONObject) then
    begin
      Exit;
    end;
    mList := TJSONObject(mCompletion).Values[TFieldNameRoutines.cKey];
    if not (mList is TJSONArray) then
    begin
      Exit;
    end;
    for mItem in TJSONArray(mList) do
    begin
      if (Length(Result) < TFieldNameRoutines.cMaxEntries) and Entry(mItem, mRoutine) then
      begin
        Result := Result + [mRoutine];
      end;
    end;
  finally
    mRoot.Free;
  end;
end;

/// <summary>Text der Datei AFileName (UTF-8, mit BOM auch andere), höchstens TDpccFieldNameRoutinesFile.cMaxBytes;
/// False, wenn sie zu groß oder nicht lesbar ist.</summary>
function ReadLimited(const AFileName: string; out AText: string): Boolean;
var
  mStream: TFileStream;
  mBytes: TBytes;
  mEncoding: TEncoding;
  mOffset: Integer;
begin
  AText := '';
  mStream := TFileStream.Create(AFileName, fmOpenRead or fmShareDenyNone);
  try
    if mStream.Size > TDpccFieldNameRoutinesFile.cMaxBytes then
    begin
      Exit(False);
    end;
    SetLength(mBytes, mStream.Size);
    if Length(mBytes) > 0 then
    begin
      mStream.ReadBuffer(mBytes[0], Length(mBytes));
    end;
  finally
    mStream.Free;
  end;
  mEncoding := nil;
  mOffset := TEncoding.GetBufferEncoding(mBytes, mEncoding, TEncoding.UTF8);
  AText := mEncoding.GetString(mBytes, mOffset, Length(mBytes) - mOffset);
  Result := True;
end;

class function TDpccFieldNameRoutinesFile.Current: TArray<TFieldNameRoutine>;
begin
  Result := CurrentOf(GetEnvironmentVariable('APPDATA'));
end;

class function TDpccFieldNameRoutinesFile.CurrentOf(const AAppData: string): TArray<TFieldNameRoutine>;
var
  mFileName, mText: string;
  mAge: TDateTime;
begin
  Result := nil;
  try
    mFileName := TDpccSettingsFiles.GlobalFile(AAppData);
    if (mFileName = '') or not FileAge(mFileName, mAge) then
    begin
      GCache := Default(TRoutinesCache);
      Exit;
    end;
    if GCache.Valid and SameText(GCache.FileName, mFileName) and (GCache.Stamp = mAge) then
    begin
      Exit(GCache.Routines);
    end;
    GCache := Default(TRoutinesCache);
    GCache.FileName := mFileName;
    GCache.Stamp := mAge;
    GCache.Valid := True;
    if ReadLimited(mFileName, mText) then
    begin
      GCache.Routines := FromText(mText);
    end;
    Result := GCache.Routines;
  except
    // Gesperrt oder unlesbar: für die Auslöser keine eigenen Routinen; beim nächsten Mal neu versuchen.
    on Exception do
    begin
      GCache := Default(TRoutinesCache);
      Result := nil;
    end;
  end;
end;

class function TDpccFieldNameRoutinesFile.Cached: Boolean;
begin
  Result := GCache.Valid;
end;

class procedure TDpccFieldNameRoutinesFile.Release;
begin
  GCache := Default(TRoutinesCache);
end;

initialization

finalization
  // Sicherheitsnetz, falls der Abbau des Plugins nicht lief: nichts vom Zwischenspeicher bleibt zurück.
  TDpccFieldNameRoutinesFile.Release;

end.
