unit dpcc.IDE.Completion.Statement;

// Befehl „Anweisung vervollständigen“ (K1) im Editor, Teil mit Open Tools API. Die Taste Alt+Eingabe belegt
// dpcc.IDE.Completion.Register (TDpccCompletionKeys); hier wird gelesen und geschrieben: Puffertext und Schreibmarke
// lesen, TDpccCompleteStatement (dpcc.Core.Editor.CompleteStatement) entscheiden lassen, die Änderungen mit einem
// Schreiber (CreateUndoableWriter) als einen Rückgängig-Schritt einsetzen, danach die Schreibmarke an die neue Stelle.
// Gilt in den Betriebsarten Plugin und Server (das Plugin ist in beiden geladen), nicht in Aus (nach der wirksamen
// Betriebsart der Sitzung, TDpccIdeSettings.EffectiveMode: unter Delphi 12 die vom Start), nur mit dem Schalter
// StatementCommand (Vorgabe an; bei jedem Tastendruck gelesen, wirkt also ohne Neustart) und nur in Delphi-Dateien.
// Ändert keine Einstellung der IDE. Ohne sichere Entscheidung bleibt der Text unverändert; die Taste gehört dann
// trotzdem dpcc (kein Zeichen, kein Ton).
// Lokale Variable aus Zuweisung deklarieren: Mit laufender Sitzung fragt der Befehl zusätzlich dpcc/declareLocal
// (Zeile "Name := Ausdruck;" mit unbekanntem Namen) und schreibt die Deklaration im selben Rückgängig-Schritt
// (dpcc.Core.Editor.DeclareLocal). Schalter: DWORD DeclareLocal (Vorgabe an), bei jedem Tastendruck gelesen; er gilt
// auch für den Eintrag „var Name: Typ anlegen“ der Liste (Start/Stop).

interface

uses
  ToolsAPI,
  dpcc.Core.Lsp.Session;

type
  TDpccStatementCommand = class
  public
    /// <summary>Gilt der Befehl gerade für die Datei AFileName (Betriebsart Plugin oder Server, Schalter an,
    /// Delphi-Datei)?</summary>
    class function Active(const AFileName: string): Boolean; static;
    /// <summary>Führt den Befehl in AView aus. False, wenn er dort nicht gilt; dann bleibt die Taste bei der IDE.
    /// </summary>
    class function Run(const AView: IOTAEditView): Boolean; overload; static;
    /// <summary>Wie oben; mit ASession zusätzlich die Deklaration einer lokalen Variable (Schalter DeclareLocal).
    /// </summary>
    class function Run(const AView: IOTAEditView; ASession: TLspSession): Boolean; overload; static;
    /// <summary>Schalter „Lokale Variable aus Zuweisung deklarieren“: DWORD DeclareLocal unter
    /// HKCU\Software\dpcc\IdePlugin, bei jedem Aufruf neu gelesen; ohne Wert an.</summary>
    class function DeclareLocalEnabled: Boolean; static;
    /// <summary>Hängt den Schalter an die Liste (TDpccServerCompletionProvider.DeclareLocalAllowed) bzw. löst ihn.
    /// </summary>
    class procedure Start; static;
    class procedure Stop; static;
  end;

implementation

uses
  Winapi.Windows,
  System.SysUtils,
  System.JSON,
  dpcc.Core.Completion.Contract,
  dpcc.Core.Completion.Providers.Server,
  dpcc.Core.Editor.CompleteStatement,
  dpcc.Core.Editor.DeclareLocal,
  dpcc.Core.Diagnostics.Guard,
  dpcc.Core.Settings.Plugin,
  dpcc.Core.Settings.OperatingMode,
  dpcc.Core.Lsp.Session.Json,
  dpcc.IDE.Foundation.Settings,
  dpcc.IDE.Foundation.EditorBuffer;

const
  /// <summary>Höchstens so lange wartet die Taste auf dpcc/declareLocal.</summary>
  cDeclareLocalTimeoutMs = 500;

/// <summary>Deklarations-Änderungen von dpcc/declareLocal für Zeile ALine; nil ohne oder bei Fehler (nur
/// protokolliert).</summary>
function DeclareEdits(ASession: TLspSession; const AFileName, AText: string;
  ALine, ACharacter: Integer): TArray<TDpccTextEdit>;
var
  mResponse: TJSONValue;
begin
  Result := nil;
  try
    ASession.Sync(AFileName, AText);
    mResponse := ASession.DeclareLocal(AFileName, ALine, ACharacter, cDeclareLocalTimeoutMs);
    try
      Result := TDpccDeclareLocal.EditsFromJson(mResponse);
    finally
      mResponse.Free;
    end;
  except
    on E: Exception do
    begin
      TDpccGuard.Log('Anweisung vervollständigen: keine Deklaration (' + TDpccGuard.ErrorText(E) + ')');
    end;
  end;
end;

class function TDpccStatementCommand.Active(const AFileName: string): Boolean;
var
  mSettings: TDpccPluginSettings;
  mExtension: string;
begin
  mSettings := TDpccIdeSettings.Current;
  mExtension := LowerCase(ExtractFileExt(AFileName));
  Result := mSettings.CompleteStatement and (TDpccIdeSettings.EffectiveMode in [TDpccOperatingMode.Plugin,
    TDpccOperatingMode.Server]) and ((mExtension = '.pas') or (mExtension = '.dpr') or (mExtension = '.dpk') or
    (mExtension = '.inc'));
end;

class function TDpccStatementCommand.Run(const AView: IOTAEditView): Boolean;
begin
  Result := Run(AView, nil);
end;

class function TDpccStatementCommand.DeclareLocalEnabled: Boolean;
var
  mKey: HKEY;
  mType, mSize, mValue: DWORD;
begin
  Result := True;
  if RegOpenKeyEx(HKEY_CURRENT_USER, cDpccRegistryKey, 0, KEY_READ, mKey) = ERROR_SUCCESS then
  begin
    try
      mValue := 1;
      mSize := SizeOf(mValue);
      if (RegQueryValueEx(mKey, TDpccPluginSettings.cDeclareLocalName, nil, @mType, @mValue, @mSize) =
        ERROR_SUCCESS) and (mType = REG_DWORD) then
      begin
        Result := mValue <> 0;
      end;
    finally
      RegCloseKey(mKey);
    end;
  end;
end;

class procedure TDpccStatementCommand.Start;
begin
  TDpccServerCompletionProvider.DeclareLocalAllowed :=
    function: Boolean
    begin
      Result := TDpccStatementCommand.DeclareLocalEnabled;
    end;
end;

class procedure TDpccStatementCommand.Stop;
begin
  TDpccServerCompletionProvider.DeclareLocalAllowed := nil;
end;

class function TDpccStatementCommand.Run(const AView: IOTAEditView; ASession: TLspSession): Boolean;
var
  mBuffer: IOTAEditBuffer;
  mText, mLineText, mAfter: string;
  mCursor: TOTAEditPos;
  mCharPos: TOTACharPos;
  mCharacter: Integer;
  mCompletion: TDpccStatementCompletion;
  mWriter: IOTAEditWriter;
  mEdit: TDpccTextEdit;
begin
  Result := False;
  if (AView = nil) or (AView.Buffer = nil) or not Active(AView.Buffer.FileName) then
  begin
    Exit;
  end;
  Result := True;
  mBuffer := AView.Buffer;
  if mBuffer.IsReadOnly then
  begin
    Exit;
  end;
  mText := TDpccEditorBuffer.Text(mBuffer);
  mCursor := AView.CursorPos;
  mLineText := TDpccEditorBuffer.LineText(AView, mCursor.Line);
  mCharacter := TLspSessionJson.ColumnToIndex(mLineText, mCursor.Col, TDpccEditorBuffer.TabStops(mBuffer));
  mCompletion := TDpccCompleteStatement.Complete(mText, mCursor.Line - 1, mCharacter,
    TDpccEditorBuffer.BlockIndent(mBuffer));
  // Dazu die Deklaration einer lokalen Variable (vor der Zeile; die Schreibmarke rückt mit).
  if (ASession <> nil) and DeclareLocalEnabled then
  begin
    mCompletion := TDpccDeclareLocal.Merge(mCompletion, DeclareEdits(ASession, mBuffer.FileName, mText,
      mCursor.Line - 1, mCharacter), mCursor.Line - 1, mCharacter);
  end;
  TDpccGuard.Log(Format('Anweisung vervollständigen (%s): Regel %s, %d Änderungen',
    [ExtractFileExt(mBuffer.FileName), TDpccCompleteStatement.RuleName(mCompletion.Rule),
    Length(mCompletion.Edits)]));
  if not mCompletion.Changed then
  begin
    Exit;
  end;
  // Ein Schreiber = ein Rückgängig-Schritt; er schreibt nur vorwärts, die Änderungen sind aufsteigend.
  mWriter := mBuffer.CreateUndoableWriter;
  for mEdit in mCompletion.Edits do
  begin
    mWriter.CopyTo(TDpccEditorBuffer.ByteOffset(mText, mEdit.StartLine, mEdit.StartCharacter));
    mWriter.DeleteTo(TDpccEditorBuffer.ByteOffset(mText, mEdit.EndLine, mEdit.EndCharacter));
    mWriter.Insert(PAnsiChar(UTF8Encode(mEdit.NewText)));
  end;
  mWriter := nil;
  // Schreibmarke an die neue Stelle (im geänderten Text).
  mAfter := TDpccCompleteStatement.Apply(mText, mCompletion);
  mCharPos := AView.PosToCharPos(TDpccEditorBuffer.ByteOffset(mAfter, mCompletion.CursorLine,
    mCompletion.CursorCharacter));
  AView.ConvertPos(False, mCursor, mCharPos);
  AView.CursorPos := mCursor;
  AView.MoveViewToCursor;
  AView.Paint;
end;

end.
