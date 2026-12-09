unit dpcc.IDE.CodeInsight.Manager.Queries;

// Fragen des Code Insight-Managers an den Editor: Welche Code Insight löst eine Taste aus (Vervollständigung nach
// ".", Parameterhilfe nach "(", XMLDoc-Tags nach "<" in ///-Zeilen #435, Mengen nach "[" #448, try…finally nach ";"
// #489, Mitglieder nach "{" in Wertdarstellungen #854, Feldnamen nach ' in FieldByName #461, Platzhalter nach "%"
// im Formatstring K6; "." nur mit „Nach dem Punkt automatisch öffnen“, CI-OPT)? Dazu die Stelle eines
// Symbolhinweises (GetHintText, mit Wert im angehaltenen Debugger #891) und eines Sprungwunschs für Strg+Klick und
// „Deklaration suchen“ (Auftrag NAV) an der Klickstelle bzw. am Cursor. Gefragt wird der Server im Hintergrund
// (dpcc.IDE.CodeInsight.Manager, dpcc.Core.Lsp.LateAnswers); hier steht nur, was der Hauptthread dafür vom Editor
// liest. Zeilen kommen aus der Zeilentabelle (TLineTable), ohne den Text in Strings je Zeile zu zerlegen.
// Position beim Sprung (UNGEPRÜFT, nur aus der ToolsAPI gelesen): GotoDefinition bekommt von der IDE keine Stelle,
// nur Index. Angenommen wird: Bei Strg+Klick ist Strg beim Aufruf noch gedrückt und die Maus steht über dem Wort, bei
// „Deklaration suchen“ (Kontextmenü, Tastatur) gilt der Cursor. Ob die IDE den Cursor bei Strg+Klick vorher (oder
// erst danach) auf die Klickstelle setzt und ob ein Rechtsklick fürs Kontextmenü ihn versetzt, ist nicht geprüft.
// Mit Diagnose = 1 schreibt GotoPlace dazu Strg, Cursor, Mausstelle und die gewählte Stelle ins Protokoll; der
// nachgereichte Sprung den Cursor bei Ankunft. Ein Lauf klärt so die Annahmen.
// Nachhelfen (TDpccAssistJump, Delphi 12 neben DelphiLSP): ClickPlace liest die Stelle eines Mausklicks aus den
// Koordinaten der Editor-Benachrichtigung (nicht aus der Mausposition des Systems) und nur die betroffenen Zeilen,
// nicht den ganzen Puffer – sie läuft bei jedem Strg+Linksklick in der Benachrichtigung der IDE.

interface

uses
  System.SysUtils,
  Vcl.Controls,
  ToolsAPI,
  dpcc.Core.Lsp.Session,
  dpcc.Core.Lsp.LateAnswers,
  dpcc.Core.Editor.Navigation;

type
  /// <summary>Stelle eines Symbolhinweises der IDE (GetHintText) samt Puffertext für den Abgleich.</summary>
  TDpccHintPlace = record
    FileName: string;
    /// <summary>Ganzer Puffertext (Sync im Hauptthread).</summary>
    Text: string;
    LineText: string;
    /// <summary>Zeile und Zeichen, 0-basiert.</summary>
    Line: Integer;
    Character: Integer;
    /// <summary>Zeile und Spalte der IDE, 1-basiert.</summary>
    HintLine: Integer;
    HintCol: Integer;
    /// <summary>Schlüssel für den Zwischenspeicher (Datei, Wort, Textstand).</summary>
    Key: TDpccHintKey;
  end;

  /// <summary>Stelle eines Sprungwunschs (Strg+Klick, „Deklaration suchen“) samt Puffertext für den Abgleich.
  /// </summary>
  TDpccGotoPlace = record
    /// <summary>Datei, Cursor und Stelle der Anfrage; Generation setzt der Manager.</summary>
    Origin: TDpccGotoOrigin;
    /// <summary>Ganzer Puffertext (Sync im Hauptthread).</summary>
    Text: string;
    /// <summary>Zeile der Anfrage (Origin.AtLine).</summary>
    LineText: string;
    /// <summary>Stelle unter der Maus (Strg+Klick) statt des Cursors.</summary>
    Mouse: Boolean;
  end;

  /// <summary>Editorposition, Auslöser und Antworten des Servers für die Einstiegspunkte der IDE.</summary>
  TDpccCodeInsightQueries = record
  public
    /// <summary>Editoransicht, in der Code Insight gerade läuft, sonst die oberste.</summary>
    class function CurrentEditView: IOTAEditView; static;
    /// <summary>Cursorzeile ist ein ///-Kommentar (XMLDoc, #435).</summary>
    class function InXmlDocLine: Boolean; static;
    /// <summary>Cursor direkt hinter name=" bzw. cref=" in einer ///-Zeile (XMLDoc, K4); das gerade getippte "
    /// steht vielleicht noch nicht im Puffer.</summary>
    class function InXmlDocValue: Boolean; static;
    /// <summary>Cursorzeile ist eine Wertdarstellung (// dpcc-debug:, [DpccDebugDisplay], #854).</summary>
    class function InDebugDisplayLine: Boolean; static;
    /// <summary>Cursor im Namen von FieldByName('…'), FindField('…') oder ParamByName('…') (#461) bzw. an einer
    /// der weiteren Stellen (FieldValues, Locate, DataField, FindComponent, completion.fieldNameRoutines).
    /// ATypedQuote: Das gerade getippte ' steht vielleicht noch nicht im Puffer. Ohne AShortForm zählt die Kurzform
    /// DS['…'] nicht (TDpccWord.OpensOnQuote: ' öffnet dort nicht von selbst).</summary>
    class function InDataNameString(ATypedQuote: Boolean; AShortForm: Boolean = True): Boolean; static;
    /// <summary>Cursor direkt hinter "%" im Formatstring von Format und Verwandten (K6). ATypedPercent: Das gerade
    /// getippte % steht vielleicht noch nicht im Puffer.</summary>
    class function InFormatString(ATypedPercent: Boolean): Boolean; static;
    /// <summary>Code Insight zu Taste AChar im Element AElement (atComment, atString …); AGuardPending fragt nach
    /// „Mit try…finally absichern“ (#489).</summary>
    class function InsightType(AChar: Char; AElement: Integer; const AGuardPending: TFunc<Boolean>;
      out AInvoke: TOTAInvokeType): TOTACodeInsightType; static;
    /// <summary>Stelle des Symbolhinweises an Zeile AHintLine, Spalte AHintCol (1-basiert) von AView; False
    /// außerhalb des Puffers.</summary>
    class function HintPlace(const AView: IOTAEditView; AHintLine, AHintCol: Integer;
      out APlace: TDpccHintPlace): Boolean; static;
    /// <summary>AHover mit dem Wert im angehaltenen Debugger davor (#891); nur sofort verfügbare Werte. Die Dauer
    /// der Auswertung steht als eigene Aktion im Einfrier-Wächter.</summary>
    class function HintWithDebugValue(const AHover: string; const APlace: TDpccHintPlace): string; static;
    /// <summary>Stelle des Sprungwunschs: an der Klickstelle (Strg gedrückt, Maus über einem Bezeichner im Editor
    /// von AView), sonst am Cursor. False (mit Zeile im Diagnoseprotokoll), wenn sie außerhalb des Puffers liegt.
    /// ADiagnose bekommt Strg, Cursor, Maus und die gewählte Stelle; nil = nicht protokolliert (kein Text, LOG1).
    /// </summary>
    class function GotoPlace(const AView: IOTAEditView; const ADiagnose: TProc<string>;
      out APlace: TDpccGotoPlace): Boolean; static;
    /// <summary>Stelle eines Mausklicks im Editor AEditor an AX/AY (Clientkoordinaten der Benachrichtigung): Ansicht,
    /// Klickstelle, Cursor und Wortgrenzen wie GotoPlace, aber ohne den Puffertext (APlace.Text bleibt leer; wer
    /// fragt, liest ihn dann). AOnWord: Unter der Maus steht ein Bezeichner (keine Zahl). False ohne Ansicht oder
    /// außerhalb des Textes.</summary>
    class function ClickPlace(const AEditor: TWinControl; AX, AY: Integer; out AView: IOTAEditView;
      out APlace: TDpccGotoPlace; out AOnWord: Boolean): Boolean; static;
    /// <summary>Text der Zeile ALine (1-basiert) der aktiven Editoransicht, wenn sie AFileName zeigt; sonst False.
    /// </summary>
    class function ActiveLineText(const AFileName: string; ALine: Integer; out AText: string): Boolean; static;
    /// <summary>Zustand für ein nachgereichtes Sprungziel: aktive Editoransicht (Datei, Cursor) mit AGeneration.
    /// </summary>
    class function GotoNow(AGeneration: Cardinal): TDpccGotoNow; static;
    /// <summary>Ist AAnswer ein Sprungziel? Nicht bei Fehler, ohne Datei und bei einer Ersatz-Unit des Servers
    /// (dpcc-ide:…), die es nicht als Datei gibt.</summary>
    class function TargetOf(const AAnswer: TDpccAnswer): Boolean; static;
    /// <summary>Grund ohne Sprungziel: der des Servers (AAnswer.NoTarget); zeigt die Antwort auf eine Ersatz-Unit
    /// (dpcc-ide:Unit.pas), NoSource mit dem Namen der Unit.</summary>
    class function NoTargetOf(const AAnswer: TDpccAnswer): TDpccNoTarget; static;
    /// <summary>Zeile fürs Diagnoseprotokoll zu einem Sprungwunsch mit Ergebnis AResult.</summary>
    class function GotoNote(AIndex: Integer; const APlace: TDpccGotoPlace; const AResult: string): string; static;
  end;

implementation

uses
  Winapi.Windows,
  System.Types,
  System.Classes,
  System.StrUtils,
  ToolsAPI.Editor,
  dpcc.Text.Lines,
  dpcc.Text.DebugDisplay,
  dpcc.Core.Diagnostics.Hangs,
  dpcc.Core.Hover.DebugValue,
  dpcc.Core.Completion.Word,
  dpcc.Core.Completion.AutoOpen,
  dpcc.Core.Settings.FieldNameRoutines,
  dpcc.Common.Configuration.FieldNameRoutines,
  dpcc.Core.Lsp.IdeMembers,
  dpcc.Core.Editor.TabStops,
  dpcc.IDE.Foundation.Settings,
  dpcc.IDE.Foundation.EditorBuffer,
  dpcc.IDE.Hover.DebugValue;

class function TDpccCodeInsightQueries.CurrentEditView: IOTAEditView;
var
  mServices: IOTACodeInsightServices;
begin
  Result := nil;
  if Supports(BorlandIDEServices, IOTACodeInsightServices, mServices) then
  begin
    mServices.GetEditView(Result);
  end;
  if Result = nil then
  begin
    Result := (BorlandIDEServices as IOTAEditorServices).TopView;
  end;
end;

class function TDpccCodeInsightQueries.InXmlDocLine: Boolean;
var
  mView: IOTAEditView;
begin
  mView := CurrentEditView;
  Result := (mView <> nil) and (mView.Buffer <> nil) and
    TrimLeft(TDpccEditorBuffer.LineText(mView, mView.CursorPos.Line)).StartsWith('///');
end;

class function TDpccCodeInsightQueries.InXmlDocValue: Boolean;
var
  mView: IOTAEditView;
  mLine: string;
  mCharacter: Integer;
begin
  mView := CurrentEditView;
  Result := False;
  if (mView = nil) or (mView.Buffer = nil) then
  begin
    Exit;
  end;
  mLine := TDpccEditorBuffer.LineText(mView, mView.CursorPos.Line);
  mCharacter := TLspSession.ColumnToIndex(mLine, mView.CursorPos.Col, TDpccEditorBuffer.TabStops(mView.Buffer));
  // Wie InDataNameString: Steht das " schon vor dem Cursor, gilt die Zeile so, sonst mit dem " an der Stelle.
  if (mCharacter > 0) and (mCharacter <= Length(mLine)) and (mLine[mCharacter] = '"') then
  begin
    Exit(TDpccAutoOpen.XmlDocTrigger(mLine, mCharacter));
  end;
  Insert('"', mLine, mCharacter + 1);
  Result := TDpccAutoOpen.XmlDocTrigger(mLine, mCharacter + 1);
end;

class function TDpccCodeInsightQueries.InDebugDisplayLine: Boolean;
var
  mView: IOTAEditView;
  mLine, mTemplate: string;
  mColumn: Integer;
  mNames: TArray<string>;
begin
  mView := CurrentEditView;
  Result := False;
  if (mView = nil) or (mView.Buffer = nil) then
  begin
    Exit;
  end;
  mLine := TDpccEditorBuffer.LineText(mView, mView.CursorPos.Line);
  Result := TDebugDisplayText.CommentTemplate(mLine, mTemplate, mColumn) or
    TDebugDisplayText.AttributeTemplate(mLine, mTemplate, mColumn) or TDebugDisplayText.CommentChildren(mLine, mNames)
    or TDebugDisplayText.AttributeChildren(mLine, mNames);
end;

class function TDpccCodeInsightQueries.InDataNameString(ATypedQuote, AShortForm: Boolean): Boolean;
var
  mView: IOTAEditView;
  mLine, mTyped: string;
  mCharacter: Integer;
  mRoutines: TArray<TFieldNameRoutine>;
  mText: TFunc<string>;
  mBuffer: string;
  mBufferRead: Boolean;
begin
  Result := False;
  mView := CurrentEditView;
  if (mView = nil) or (mView.Buffer = nil) then
  begin
    Exit;
  end;
  mLine := TDpccEditorBuffer.LineText(mView, mView.CursorPos.Line);
  mCharacter := TLspSession.ColumnToIndex(mLine, mView.CursorPos.Col, TDpccEditorBuffer.TabStops(mView.Buffer));
  // Mit den eigenen Hilfsroutinen aus completion.fieldNameRoutines (settings.json), wie der Server.
  mRoutines := TDpccFieldNameRoutinesFile.Current;
  if AShortForm then
  begin
    Result := TDpccWord.InDataNameString(mLine, mCharacter, mRoutines);
  end
  else
  begin
    Result := TDpccWord.OpensOnQuote(mLine, mCharacter, mRoutines);
  end;
  mTyped := mLine;
  if not Result and ATypedQuote then
  begin
    Insert('''', mTyped, mCharacter + 1);
    if AShortForm then
    begin
      Result := TDpccWord.InDataNameString(mTyped, mCharacter + 1, mRoutines);
    end
    else
    begin
      Result := TDpccWord.OpensOnQuote(mTyped, mCharacter + 1, mRoutines);
    end;
  end;
  // FieldByName('…') ohne Datenmenge davor im Rumpf von "with Q do": Den Text der Unit liest dpcc nur, wenn die
  // Zeile nach einem solchen Aufruf aussieht, und je Abfrage höchstens einmal (auch für mLine und mTyped).
  if not Result then
  begin
    mBufferRead := False;
    mText :=
      function: string
      begin
        if not mBufferRead then
        begin
          mBuffer := TDpccEditorBuffer.Text(mView.Buffer);
          mBufferRead := True;
        end;
        Result := mBuffer;
      end;
    Result := TDpccWord.InWithDataNameString(mLine, mCharacter, mView.CursorPos.Line - 1, mText) or
      (ATypedQuote and TDpccWord.InWithDataNameString(mTyped, mCharacter + 1, mView.CursorPos.Line - 1, mText));
  end;
end;

class function TDpccCodeInsightQueries.InFormatString(ATypedPercent: Boolean): Boolean;
var
  mView: IOTAEditView;
  mLine: string;
  mCharacter: Integer;
begin
  Result := False;
  mView := CurrentEditView;
  if (mView = nil) or (mView.Buffer = nil) then
  begin
    Exit;
  end;
  mLine := TDpccEditorBuffer.LineText(mView, mView.CursorPos.Line);
  mCharacter := TLspSession.ColumnToIndex(mLine, mView.CursorPos.Col, TDpccEditorBuffer.TabStops(mView.Buffer));
  Result := TDpccWord.InFormatString(mLine, mCharacter);
  if not Result and ATypedPercent then
  begin
    Insert('%', mLine, mCharacter + 1);
    Result := TDpccWord.InFormatString(mLine, mCharacter + 1);
  end;
end;

/// <summary>Auslöser, die nicht vom Text um den Cursor abhängen: #0 Vervollständigung (Strg+Leer), "." nach dem
/// Punkt, #1 Parameterhilfe (Strg+Umschalt+Leer), "(" und ",", "&lt;" und "[", #2 Browse (Strg+Klick), #3
/// Symbolhinweis. Mit Zeitgeber: nach der in den Editoroptionen eingestellten Verzögerung.</summary>
function FixedType(AChar: Char; out AInvoke: TOTAInvokeType): TOTACodeInsightType;
begin
  AInvoke := itManual;
  case AChar of
    #0, '.', '<', '[':
      Result := citCodeInsight;
    #1, '(', ',':
      Result := citParameterCodeInsight;
    #2:
      Result := citBrowseCodeInsight;
    #3:
      Result := citHintCodeInsight;
  else
    Result := citNone;
  end;
  if CharInSet(AChar, ['.', '<', '[', '(', ',']) then
  begin
    AInvoke := itTimer;
  end;
end;

/// <summary>Auslöser, die vom Text um den Cursor abhängen: ";" hinter einem übernommenen Konstruktor (#489), "{" in
/// einer Wertdarstellung (#854), ' in FieldByName( (#461), "%" im Formatstring (K6), " hinter name= bzw. cref= in
/// einer ///-Zeile (K4). Immer mit Zeitgeber.</summary>
function ContextType(AChar: Char; const AGuardPending: TFunc<Boolean>): Boolean;
begin
  case AChar of
    ';':
      Result := AGuardPending();
    '{':
      Result := TDpccCodeInsightQueries.InDebugDisplayLine;
    '''':
      // Kurzform DS['…'] nicht von selbst: Ob DS eine Datenmenge ist, weiß erst der Server.
      Result := TDpccCodeInsightQueries.InDataNameString(True, False);
    '%':
      Result := TDpccCodeInsightQueries.InFormatString(True);
    '"':
      Result := TDpccCodeInsightQueries.InXmlDocValue;
  else
    Result := False;
  end;
end;

/// <summary>Vervollständigung in Kommentar oder String, die trotzdem gilt: XMLDoc in ///-Zeilen (#435, K4: Tags,
/// Namen, Verweise), Feld- und Parameternamen im String (#461), Platzhalter in Wertdarstellungen (#854) und im
/// Formatstring (K6); die Einträge kommen vom Server.
/// </summary>
function KeptInside(AChar: Char; AElement: Integer): Boolean;
begin
  if ((AChar = '<') or (AElement = atComment)) and TDpccCodeInsightQueries.InXmlDocLine then
  begin
    Exit(True);
  end;
  if (AElement = atString) and (TDpccCodeInsightQueries.InDataNameString(AChar = '''') or
    TDpccCodeInsightQueries.InFormatString(AChar = '%')) then
  begin
    Exit(True);
  end;
  Result := ((AElement = atComment) or (AElement = atString)) and TDpccCodeInsightQueries.InDebugDisplayLine;
end;

class function TDpccCodeInsightQueries.InsightType(AChar: Char; AElement: Integer;
  const AGuardPending: TFunc<Boolean>; out AInvoke: TOTAInvokeType): TOTACodeInsightType;
begin
  Result := FixedType(AChar, AInvoke);
  // CI-OPT: „Nach dem Punkt automatisch öffnen“ aus → nach „.“ keine Code Insight; Strg+Leertaste (#0) bleibt.
  if not TDpccAutoOpen.TriggerAllowed(AChar, TDpccIdeSettings.Current.OpenAfterDot) then
  begin
    AInvoke := itManual;
    Exit(citNone);
  end;
  if CharInSet(AChar, [';', '{', '''', '%', '"']) and ContextType(AChar, AGuardPending) then
  begin
    Result := citCodeInsight;
    AInvoke := itTimer;
  end;
  // In Kommentaren und Strings keine Vervollständigung (#435), außer KeptInside; "<" außerhalb davon ist ein
  // Vergleich, keine Auslösung.
  if (Result = citCodeInsight) and KeptInside(AChar, AElement) then
  begin
    Exit;
  end;
  if (AChar = '<') or ((Result in [citCodeInsight, citParameterCodeInsight]) and
    ((AElement = atComment) or (AElement = atString))) then
  begin
    Result := citNone;
  end;
end;

/// <summary>Wert im angehaltenen Debugger (#891) vor dem Hover-Text; nur sofort verfügbare Werte, die IDE wartet
/// nicht.</summary>
function WithDebugValue(const AHover, ALine, AFileName: string; ACharacter, AHintLine: Integer): string;
var
  mDebugText: string;
  mActivity: IInterface;
begin
  Result := AHover;
  if not TDpccIdeSettings.Current.DebugHoverValues or not TDpccIdeDebugValues.Stopped then
  begin
    Exit;
  end;
  // Eigene Aktion: Wie lange die Auswertung im Debugger den Hauptthread hält, sieht der Einfrier-Wächter getrennt.
  mActivity := TDpccActivity.Scope('Symbolhinweis: Wert im Debugger');
  mDebugText := TDpccIdeDebugValues.EvaluateNow(TDpccDebugExpression.AtCharacter(ALine, ACharacter), AFileName,
    AHintLine).PlainText;
  mActivity := nil;
  if (mDebugText <> '') and (Result <> '') then
  begin
    Result := mDebugText + #13#10#13#10 + Result;
  end
  else if mDebugText <> '' then
  begin
    Result := mDebugText;
  end;
end;

/// <summary>Zeile ALine (0-basiert) von AText ohne Umbruch, über die Zeilentabelle ATable; '' außerhalb.</summary>
function LineOf(const AText: string; const ATable: TLineTable; ALine: Integer): string;
begin
  Result := '';
  if (ALine >= 0) and (ALine < ATable.LineCount) then
  begin
    Result := Copy(AText, ATable.LineStart(ALine) + 1, ATable.LineContentEnd(ALine) - ATable.LineStart(ALine));
  end;
end;

class function TDpccCodeInsightQueries.HintPlace(const AView: IOTAEditView; AHintLine, AHintCol: Integer;
  out APlace: TDpccHintPlace): Boolean;
var
  mTable: TLineTable;
begin
  APlace := Default(TDpccHintPlace);
  APlace.Text := TDpccEditorBuffer.Text(AView.Buffer);
  mTable := TLineTable.Build(APlace.Text);
  Result := (AHintLine >= 1) and (AHintLine <= mTable.LineCount);
  if not Result then
  begin
    Exit;
  end;
  APlace.FileName := AView.Buffer.FileName;
  APlace.HintLine := AHintLine;
  APlace.HintCol := AHintCol;
  APlace.Line := AHintLine - 1;
  APlace.LineText := LineOf(APlace.Text, mTable, APlace.Line);
  APlace.Character := TLspSession.ColumnToIndex(APlace.LineText, AHintCol, TDpccEditorBuffer.TabStops(AView.Buffer));
  APlace.Key := TDpccHintKey.Make(APlace.FileName, APlace.LineText, APlace.Line, APlace.Character,
    TDpccHintKey.HashOf(APlace.Text));
end;

class function TDpccCodeInsightQueries.HintWithDebugValue(const AHover: string; const APlace: TDpccHintPlace): string;
begin
  Result := WithDebugValue(AHover, APlace.LineText, APlace.FileName, APlace.Character, APlace.HintLine);
end;

class function TDpccCodeInsightQueries.TargetOf(const AAnswer: TDpccAnswer): Boolean;
begin
  // Ersatz-Units des Servers (dpcc-ide:…) gibt es nicht als Datei: kein Sprungziel für Strg+Klick.
  Result := (AAnswer.Error = TDpccAnswerError.None) and AAnswer.Found and (AAnswer.FileName <> '') and
    not TDpccIdeMembers.IsIdePath(AAnswer.FileName);
end;

class function TDpccCodeInsightQueries.NoTargetOf(const AAnswer: TDpccAnswer): TDpccNoTarget;
begin
  Result := AAnswer.NoTarget;
  // Älterer Server: Ziel in einer Ersatz-Unit aus der RTTI der Packages (dpcc-ide:Vcl.Forms.pas), ohne Quelltext.
  if AAnswer.Found and TDpccIdeMembers.IsIdePath(AAnswer.FileName) then
  begin
    Result.Reason := TDpccNoTargetReason.NoSource;
    Result.Name := ChangeFileExt(Copy(AAnswer.FileName, Length(TDpccIdeMembers.cPathPrefix) + 1, MaxInt), '');
  end;
end;

/// <summary>Stelle unter der Maus im Editor von AView: Zeile (1-basiert) und Zeichen (0-basiert) über einem
/// Bezeichner; False außerhalb des Editors oder neben einem Bezeichner. Zeilen aus AText über ATable.</summary>
function MousePosition(const AView: IOTAEditView; const AText: string; const ATable: TLineTable;
  const ATabStops: TDpccTabStops; out ALine, ACharacter: Integer): Boolean;
var
  mServices: INTACodeEditorServices;
  mEditor: TWinControl;
  mState: INTACodeEditorState;
  mPoint: TPoint;
  mColumn, mVisibleLine: Integer;
  mLineText: string;
begin
  Result := False;
  ALine := 0;
  ACharacter := 0;
  if not Supports(BorlandIDEServices, INTACodeEditorServices, mServices) then
  begin
    Exit;
  end;
  mEditor := mServices.GetEditorForView(AView);
  if (mEditor = nil) or not mEditor.HandleAllocated then
  begin
    Exit;
  end;
  mPoint := mEditor.ScreenToClient(Mouse.CursorPos);
  if not PtInRect(mEditor.ClientRect, mPoint) then
  begin
    Exit;
  end;
  mState := mServices.EditorState[mEditor];
  if (mState = nil) or not mState.PointToCharacterPos(mPoint, mColumn, mVisibleLine) then
  begin
    Exit;
  end;
  ALine := mState.LineState[mVisibleLine].LogicalLineNum;
  if (ALine < 1) or (ALine > ATable.LineCount) then
  begin
    Exit;
  end;
  mLineText := LineOf(AText, ATable, ALine - 1);
  ACharacter := TLspSession.ColumnToIndex(mLineText, mColumn, ATabStops);
  Result := (ACharacter < Length(mLineText)) and TDpccWord.IsIdentifierChar(mLineText[ACharacter + 1]);
end;

class function TDpccCodeInsightQueries.GotoPlace(const AView: IOTAEditView; const ADiagnose: TProc<string>;
  out APlace: TDpccGotoPlace): Boolean;
var
  mTable: TLineTable;
  mCursor: TOTAEditPos;
  mTabStops: TDpccTabStops;
  mMouseLine, mMouseCharacter: Integer;
  mMouseOver, mMouseValid, mCtrlDown: Boolean;
  mCaret, mAt: TPoint;
  mCaretLineText: string;
begin
  APlace := Default(TDpccGotoPlace);
  APlace.Text := TDpccEditorBuffer.Text(AView.Buffer);
  mTable := TLineTable.Build(APlace.Text);
  mTabStops := TDpccEditorBuffer.TabStops(AView.Buffer);
  // Die synchrone Schnittstelle übergibt keine Klickstelle. Bei Strg+Klick gilt die Stelle unter der Maus (ob die
  // IDE den Cursor vorher dorthin setzt, ist nicht geprüft), sonst der Cursor („Deklaration suchen“, Alt+↑).
  mCursor := AView.CursorPos;
  mCaret := TPoint.Create(-1, mCursor.Line);
  mCaretLineText := '';
  if (mCursor.Line >= 1) and (mCursor.Line <= mTable.LineCount) then
  begin
    mCaretLineText := LineOf(APlace.Text, mTable, mCursor.Line - 1);
    mCaret.X := TLspSession.ColumnToIndex(mCaretLineText, mCursor.Col, mTabStops);
  end;
  mCtrlDown := GetKeyState(VK_CONTROL) < 0;
  // Die Mausstelle auch ohne Strg: nur fürs Diagnoseprotokoll.
  mMouseOver := MousePosition(AView, APlace.Text, mTable, mTabStops, mMouseLine, mMouseCharacter);
  mMouseValid := mCtrlDown and mMouseOver;
  mAt := TDpccGotoDefinition.ChoosePosition(mCtrlDown, mMouseValid, TPoint.Create(mMouseCharacter, mMouseLine),
    mCaret);
  // Ein Lauf mit Diagnose = 1 klärt, welche Stelle die IDE meint (Annahmen im Kopf der Unit). Ohne ADiagnose (nicht
  // protokolliert, LOG1) kein Text.
  if Assigned(ADiagnose) then
  begin
    ADiagnose(Format('Stelle der IDE keine (nur Index), Strg %s, Cursor %d:%d (Editorspalte %d), Maus %s %d:%d, ' +
      'gefragt %d:%d (%s)', [BoolToStr(mCtrlDown, True), mCaret.Y, mCaret.X + 1, mCursor.Col,
      IfThen(mMouseOver, 'über Bezeichner', 'nicht über Bezeichner'), mMouseLine, mMouseCharacter + 1, mAt.Y,
      mAt.X + 1, IfThen(mMouseValid, 'Maus', 'Cursor')]));
  end;
  Result := (mAt.X >= 0) and (mAt.Y >= 1) and (mAt.Y <= mTable.LineCount);
  if not Result then
  begin
    if Assigned(ADiagnose) then
    begin
      ADiagnose(Format('Ende: Zeile %d außerhalb des Puffers (%d Zeilen)', [mAt.Y, mTable.LineCount]));
    end;
    Exit;
  end;
  APlace.Origin.FileName := AView.Buffer.FileName;
  APlace.Origin.CaretLine := mCaret.Y;
  APlace.Origin.CaretCharacter := mCaret.X;
  APlace.Origin.AtLine := mAt.Y;
  APlace.Origin.AtCharacter := mAt.X;
  APlace.Origin.StartedMs := TThread.GetTickCount64;
  APlace.LineText := LineOf(APlace.Text, mTable, mAt.Y - 1);
  APlace.Mouse := mMouseValid;
  APlace.Origin.AtMouse := mMouseValid;
  // Für das Urteil über eine nachgereichte Antwort: der Bezeichner an Klickstelle und Cursor (gleiches Wort genügt).
  TDpccLateGoto.WordRange(APlace.LineText, mAt.X, APlace.Origin.AtWordStart, APlace.Origin.AtWordEnd);
  TDpccLateGoto.WordRange(mCaretLineText, mCaret.X, APlace.Origin.CaretWordStart, APlace.Origin.CaretWordEnd);
end;

class function TDpccCodeInsightQueries.ClickPlace(const AEditor: TWinControl; AX, AY: Integer;
  out AView: IOTAEditView; out APlace: TDpccGotoPlace; out AOnWord: Boolean): Boolean;
var
  mServices: INTACodeEditorServices;
  mState: INTACodeEditorState;
  mColumn, mVisibleLine, mLine, mCharacter, mWordStart: Integer;
  mCursor: TOTAEditPos;
  mTabStops: TDpccTabStops;
  mCaretLineText: string;
begin
  Result := False;
  AView := nil;
  APlace := Default(TDpccGotoPlace);
  AOnWord := False;
  if (AEditor = nil) or not Supports(BorlandIDEServices, INTACodeEditorServices, mServices) then
  begin
    Exit;
  end;
  mState := mServices.EditorState[AEditor];
  if (mState = nil) or not mState.PointToCharacterPos(Point(AX, AY), mColumn, mVisibleLine) then
  begin
    Exit;
  end;
  AView := mState.View;
  mLine := mState.LineState[mVisibleLine].LogicalLineNum;
  if (AView = nil) or (AView.Buffer = nil) or (mLine < 1) then
  begin
    AView := nil;
    Exit;
  end;
  mTabStops := TDpccEditorBuffer.TabStops(AView.Buffer);
  APlace.LineText := TDpccEditorBuffer.LineText(AView, mLine);
  mCharacter := TLspSession.ColumnToIndex(APlace.LineText, mColumn, mTabStops);
  APlace.Mouse := True;
  APlace.Origin.FileName := AView.Buffer.FileName;
  APlace.Origin.AtLine := mLine;
  APlace.Origin.AtCharacter := mCharacter;
  APlace.Origin.AtMouse := True;
  APlace.Origin.StartedMs := TThread.GetTickCount64;
  // Der Cursor beim Drücken der Maustaste: Ob die IDE ihn bei Strg+Klick auf die Klickstelle setzt, ist nicht
  // geprüft; das Urteil lässt deshalb beide Wörter gelten (TDpccLateGoto.Verdict).
  mCursor := AView.CursorPos;
  mCaretLineText := TDpccEditorBuffer.LineText(AView, mCursor.Line);
  APlace.Origin.CaretLine := mCursor.Line;
  APlace.Origin.CaretCharacter := TLspSession.ColumnToIndex(mCaretLineText, mCursor.Col, mTabStops);
  TDpccLateGoto.WordRange(mCaretLineText, APlace.Origin.CaretCharacter, APlace.Origin.CaretWordStart,
    APlace.Origin.CaretWordEnd);
  // Genau unter der Maus muss ein Bezeichner stehen (nicht nur direkt davor), und er beginnt nicht mit einer Ziffer.
  if (mCharacter >= 0) and (mCharacter < Length(APlace.LineText)) and
    TDpccWord.IsIdentifierChar(APlace.LineText[mCharacter + 1]) then
  begin
    TDpccLateGoto.WordRange(APlace.LineText, mCharacter, APlace.Origin.AtWordStart, APlace.Origin.AtWordEnd);
    mWordStart := APlace.Origin.AtWordStart;
    AOnWord := (mWordStart >= 0) and (mWordStart < Length(APlace.LineText)) and
      not CharInSet(APlace.LineText[mWordStart + 1], ['0'..'9']);
  end;
  Result := True;
end;

class function TDpccCodeInsightQueries.ActiveLineText(const AFileName: string; ALine: Integer;
  out AText: string): Boolean;
var
  mView: IOTAEditView;
begin
  AText := '';
  mView := TDpccEditorBuffer.ActiveView;
  Result := (mView <> nil) and (mView.Buffer <> nil) and SameFileName(mView.Buffer.FileName, AFileName) and
    (ALine >= 1);
  if Result then
  begin
    AText := TDpccEditorBuffer.LineText(mView, ALine);
  end;
end;

class function TDpccCodeInsightQueries.GotoNow(AGeneration: Cardinal): TDpccGotoNow;
var
  mView: IOTAEditView;
  mCursor: TOTAEditPos;
begin
  Result := Default(TDpccGotoNow);
  Result.Generation := AGeneration;
  Result.NowMs := TThread.GetTickCount64;
  // Nicht CurrentEditView: Außerhalb eines Aufrufs der IDE gilt die aktive Ansicht.
  mView := TDpccEditorBuffer.ActiveView;
  if (mView = nil) or (mView.Buffer = nil) then
  begin
    Exit;
  end;
  mCursor := mView.CursorPos;
  Result.FileName := mView.Buffer.FileName;
  Result.CaretLine := mCursor.Line;
  Result.CaretCharacter := TLspSession.ColumnToIndex(TDpccEditorBuffer.LineText(mView, mCursor.Line), mCursor.Col,
    TDpccEditorBuffer.TabStops(mView.Buffer));
end;

class function TDpccCodeInsightQueries.GotoNote(AIndex: Integer; const APlace: TDpccGotoPlace;
  const AResult: string): string;
begin
  Result := Format('Gehe zu Definition (Index %d) (%s), Zeile %d, Zeichen %d (%s): %s',
    [AIndex, ExtractFileExt(APlace.Origin.FileName), APlace.Origin.AtLine, APlace.Origin.AtCharacter,
    IfThen(APlace.Mouse, 'Maus', 'Cursor'), AResult]);
end;

end.
