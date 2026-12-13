unit dpcc.IDE.Completion.Placeholders;

// Platzhalter-Modus im Editor nach dem Einsetzen eines Eintrags mit Platzhaltern (#51).
// Die IDE kennt keine LSP-Snippets (insertTextFormat 2); dpcc führt die Platzhalter selbst
// (Modell: dpcc.Core.Completion.Placeholders).
//   - Der aktuelle Platzhalter ist markiert, Tippen ersetzt die Vorgabe.
//   - Tab springt weiter, Umschalt+Tab zurück, nach dem letzten an die
//     Endposition ($0). Enter beendet und springt an die Endposition, Esc
//     beendet an Ort und Stelle. Die Tasten kommen über den gemeinsamen Hook
//     (Priorität nach Vervollständigung und Parameter-Hint), nur solange der
//     Modus läuft.
//   - Verknüpfte Platzhalter: Nach jeder Änderung im aktuellen Platzhalter
//     gleicht dpcc die übrigen mit derselben Nummer an (gleich danach per
//     ForceQueue, nicht in der Benachrichtigung).
//   - Zeichnen (eckige 1-px-Rahmen in Farben des Editors, TDpccIdeStyle.ListColors, S8):
//     aktueller Platzhalter durchgezogen umrahmt in Look.PlaceholderFrame der Stufe (LOOK1: Intensiv Akzent,
//     Dezent Textfarbe, Unscheinbar gedämpft; TDpccIdeStyle.Look), verknüpfte gestrichelt,
//     die übrigen gepunktet (beide gedämpft); hinter der Zeile gedämpft die Fußzeile
//     „Platzhalter 1 / 3 · Tab weiter · Esc fertig“.
//   - Eine Änderung außerhalb, ein Wechsel der Ansicht oder Esc beendet den Modus.
//   - Das Ende des Modus schreibt nicht in den Puffer und fasst die Undo-Liste nicht an: Tab nach dem letzten
//     Platzhalter und Enter setzen nur den Cursor an die Endposition, Esc lässt Cursor und Markierung, wie sie sind.
//     Der Text bleibt, wie er eingesetzt und getippt wurde; Strg+Z nimmt das Einsetzen, die Eingaben und die
//     Angleichungen in den Schritten der IDE zurück. Früher nahm dpcc beim regulären Ende alles über
//     IOTAEditBuffer.Undo zurück und schrieb es als einen Schritt neu. In Delphi 12 ging dabei Text verloren: Nach
//     Tab am einzigen Platzhalter fehlten das Eingesetzte und das davor Getippte der Zeile. Was ein Undo der IDE
//     zurücknimmt, legt sie selbst fest (Gruppenweise rückgängig); darauf baut dpcc nicht mehr.
//   - Art der Sitzung (K2, Schritt 4b, TDpccPlaceholderKind): Start merkt sich, ob die Platzhalter vorbelegte
//     Argumente sind. Nur dann öffnet Tippen im Platzhalter die Liste (ListOnTyping) und EndArguments beendet die
//     Sitzung regulär, wenn ein Esc den Parameter-Hint schließt. Vorlagen und alle übrigen Sitzungen bleiben, wie
//     sie waren.
//   - Eigene Änderung davor (BeginOwnEdit/EndOwnEdit): Übernimmt der Nutzer im Platzhalter einen Listeneintrag mit
//     Zusatzänderungen vor den Platzhaltern (Deklaration einer lokalen Variable, uses), bleibt der Modus; die
//     Platzhalter rücken mit. OnSelected meldet bei vorbelegten Argumenten jeden markierten Platzhalter (die
//     Vervollständigung öffnet dort bei Bedarf die Liste).

interface

uses
  Winapi.Windows,
  System.SysUtils,
  System.Classes,
  System.Types,
  ToolsAPI,
  ToolsAPI.Editor,
  dpcc.Core.Completion.Placeholders,
  dpcc.IDE.Foundation.KeyHook;

type
  TDpccEditorPlaceholders = class
  private type
    TEvents = class(TNTACodeEditorNotifier)
    protected
      function AllowedEvents: TCodeEditorEvents; override;
      function AllowedLineStages: TPaintLineStages; override;
    end;

    TKeys = class(TDpccKeyClient)
    private
      FOwner: TDpccEditorPlaceholders;
    protected
      function WantsKey(AKey: Word; AShift: TShiftState): Boolean; override;
      procedure HandleKey(AKey: Word; AShift: TShiftState); override;
    public
      constructor Create(AOwner: TDpccEditorPlaceholders);
    end;
  private
    FSession: TDpccPlaceholderSession;
    FView: IOTAEditView;
    FFileName: string;
    FKeys: TKeys;
    FEvents: TEvents;
    FEventsRef: INTACodeEditorEvents;
    FEventsIndex: Integer;
    // dpcc schreibt gerade selbst (verknüpfte Platzhalter): Benachrichtigungen übergehen.
    FApplying: Boolean;
    FMirrorQueued: Boolean;
    // Art der laufenden Sitzung (K2); ohne Sitzung Template.
    FKind: TDpccPlaceholderKind;
    FOnSelected: TProc<Integer>;
    procedure SelectCurrent;
    /// <summary>Rahmen und Fußzeile neu zeichnen lassen.</summary>
    procedure Invalidate;
    procedure MoveTo(AOffset: Integer);
    /// <summary>Reguläres Ende: AToEnd setzt den Cursor an die Endposition, sonst bleibt er. Schreibt nie in den
    /// Puffer. AReason: Anlass für das Ablaufprotokoll.</summary>
    procedure Finish(AToEnd: Boolean; const AReason: string);
    procedure ApplyMirrors;
    function CursorOffset(const AText: string): Integer;
    function EditPos(const AText: string; AOffset: Integer): TOTAEditPos;
    procedure PaintLine(const Rect: TRect; const Stage: TPaintLineStage; const BeforeEvent: Boolean;
      var AllowDefaultPainting: Boolean; const Context: INTACodeEditorPaintContext);
    function WantsKey(AKey: Word; AShift: TShiftState): Boolean;
    procedure HandleKey(AKey: Word; AShift: TShiftState);
  public
    constructor Create;
    destructor Destroy; override;
    /// <summary>ABefore: Puffertext vor dem Einsetzen (ohne Wirkung, seit das Ende des Modus die Undo-Schritte nicht
    /// mehr zusammenfasst), ADocument: Text danach, AOffset: Anfang der Vorlage darin. Ohne Platzhalter steht nur der
    /// Cursor an der Endposition.</summary>
    procedure Start(const AView: IOTAEditView; const ABefore, ADocument: string; AOffset: Integer;
      const AExpansion: TDpccPlaceholderExpansion); overload;
    /// <summary>Wie oben, mit verknüpften Platzhaltern außerhalb der Vorlage (Offsets in ADocument, #473); AKind:
    /// Art der Sitzung (K2).</summary>
    procedure Start(const AView: IOTAEditView; const ABefore, ADocument: string; AOffset: Integer;
      const AExpansion: TDpccPlaceholderExpansion; const ALinked: TArray<TDpccPlaceholderField>;
      AKind: TDpccPlaceholderKind = TDpccPlaceholderKind.Template); overload;
    procedure Stop;
    function Active: Boolean;
    /// <summary>Art der laufenden Sitzung; ohne Sitzung Template.</summary>
    function Kind: TDpccPlaceholderKind;
    /// <summary>Läuft eine Sitzung mit vorbelegten Argumenten (K2)?</summary>
    function ArgumentsActive: Boolean;
    /// <summary>Beendet eine laufende Argument-Sitzung wie Esc: an Ort und Stelle, der Text bleibt. Andere Sitzungen
    /// bleiben. True, wenn eine Argument-Sitzung endete.</summary>
    function EndArguments: Boolean;
    /// <summary>Aus EditorViewModified.</summary>
    procedure EditorModified(const AView: IOTAEditView);
    /// <summary>dpcc schreibt gleich selbst in den Puffer (Listeneintrag im Platzhalter): Benachrichtigungen bis
    /// EndOwnEdit übergehen. Ohne Sitzung ohne Wirkung.</summary>
    procedure BeginOwnEdit;
    /// <summary>Das Schreiben ist vorbei. ABefore: geschriebene Zusatzänderungen außerhalb der Platzhalter mit
    /// Zeichen-Offsets im Text vor dem Schreiben, aufsteigend. Liegen sie vor allen Platzhaltern, rücken diese mit,
    /// und die Sitzung gleicht sich mit dem Puffer von AView ab; sonst endet sie.</summary>
    procedure EndOwnEdit(const AView: IOTAEditView; const ABefore: TDpccPlaceholderEdits);
    /// <summary>Nur bei vorbelegten Argumenten: Ein Platzhalter wurde markiert (Start, Tab, Umschalt+Tab); Nummer des
    /// Platzhalters. Im Hauptthread, gleich nach dem Markieren.</summary>
    property OnSelected: TProc<Integer> read FOnSelected write FOnSelected;
  end;

implementation

uses
  dpcc.Core.Diagnostics.MainThread,
  System.Math,
  Vcl.Graphics,
  dpcc.Core.Diagnostics.Guard,
  dpcc.Core.Diagnostics.Flow,
  dpcc.Core.Lsp.Session,
  dpcc.Core.Style.Color,
  dpcc.Core.Style.Palette,
  dpcc.Core.Style.Look,
  dpcc.Core.Editor.TabStops,
  dpcc.IDE.Foundation.EditorBuffer,
  dpcc.IDE.Foundation.EditorStyle,
  dpcc.UI.Completion.Strings,
  dpcc.IDE.Foundation.EditorRefresh;

/// <summary>Zeile ALine (0-basiert) aus AText ohne Zeilenende.</summary>
function LineOf(const AText: string; ALine: Integer): string;
var
  mLines: TArray<string>;
begin
  mLines := AText.Replace(#13, '').Split([#10]);
  if (ALine >= 0) and (ALine <= High(mLines)) then
  begin
    Result := mLines[ALine];
  end
  else
  begin
    Result := '';
  end;
end;

function ByteOffset(const AText: string; AOffset: Integer): Integer;
begin
  Result := TEncoding.UTF8.GetByteCount(Copy(AText, 1, AOffset));
end;

{ TDpccEditorPlaceholders.TEvents }

function TDpccEditorPlaceholders.TEvents.AllowedEvents: TCodeEditorEvents;
begin
  Result := [cevPaintLineEvents];
end;

function TDpccEditorPlaceholders.TEvents.AllowedLineStages: TPaintLineStages;
begin
  Result := [plsEndPaint];
end;

{ TDpccEditorPlaceholders.TKeys }

constructor TDpccEditorPlaceholders.TKeys.Create(AOwner: TDpccEditorPlaceholders);
begin
  // Nach Vervollständigung (0) und Parameter-Hint (10): Tab und Esc gehören zuerst deren Fenstern.
  inherited Create(20);
  FOwner := AOwner;
end;

function TDpccEditorPlaceholders.TKeys.WantsKey(AKey: Word; AShift: TShiftState): Boolean;
begin
  Result := FOwner.WantsKey(AKey, AShift);
end;

procedure TDpccEditorPlaceholders.TKeys.HandleKey(AKey: Word; AShift: TShiftState);
begin
  try
    FOwner.HandleKey(AKey, AShift);
  except
    on E: Exception do
    begin
      FOwner.Stop;
      TDpccGuard.Report(TDpccFeature.Completion, E);
    end;
  end;
end;

{ TDpccEditorPlaceholders }

constructor TDpccEditorPlaceholders.Create;
var
  mServices: INTACodeEditorServices;
begin
  inherited Create;
  FKeys := TKeys.Create(Self);
  FEventsIndex := -1;
  FEvents := TEvents.Create;
  FEventsRef := FEvents;
  FEvents.OnEditorPaintLine := PaintLine;
  if Supports(BorlandIDEServices, INTACodeEditorServices, mServices) then
  begin
    FEventsIndex := mServices.AddEditorEventsNotifier(FEventsRef);
  end;
end;

destructor TDpccEditorPlaceholders.Destroy;
var
  mServices: INTACodeEditorServices;
begin
  // Erst abmelden, dann freigeben (#493).
  Stop;
  if (FEventsIndex >= 0) and Supports(BorlandIDEServices, INTACodeEditorServices, mServices) then
  begin
    mServices.RemoveEditorEventsNotifier(FEventsIndex);
  end;
  if FEvents <> nil then
  begin
    FEvents.OnEditorPaintLine := nil;
  end;
  FEventsRef := nil;
  FKeys.Free;
  inherited Destroy;
end;

function TDpccEditorPlaceholders.Active: Boolean;
begin
  Result := FSession <> nil;
end;

function TDpccEditorPlaceholders.Kind: TDpccPlaceholderKind;
begin
  if Active then
  begin
    Result := FKind;
  end
  else
  begin
    Result := TDpccPlaceholderKind.Template;
  end;
end;

function TDpccEditorPlaceholders.ArgumentsActive: Boolean;
begin
  Result := TDpccPlaceholderRules.EndsWithHint(Active, FKind);
end;

function TDpccEditorPlaceholders.EndArguments: Boolean;
begin
  Result := ArgumentsActive;
  if not Result then
  begin
    Exit;
  end;
  // Wie Esc im Modus (HandleKey): erst ausstehende Angleichungen, dann regulär beenden. Ein Fehler beendet den Modus;
  // melden muss ihn der Aufrufer.
  try
    ApplyMirrors;
    if Active then
    begin
      Finish(False, 'Esc im Parameter-Hint');
    end;
  except
    Stop;
    raise;
  end;
end;

procedure TDpccEditorPlaceholders.Start(const AView: IOTAEditView; const ABefore, ADocument: string;
  AOffset: Integer; const AExpansion: TDpccPlaceholderExpansion);
begin
  Start(AView, ABefore, ADocument, AOffset, AExpansion, nil);
end;

procedure TDpccEditorPlaceholders.Start(const AView: IOTAEditView; const ABefore, ADocument: string;
  AOffset: Integer; const AExpansion: TDpccPlaceholderExpansion; const ALinked: TArray<TDpccPlaceholderField>;
  AKind: TDpccPlaceholderKind);
var
  mField: TDpccPlaceholderField;
begin
  Stop;
  if (AView = nil) or (AView.Buffer = nil) then
  begin
    Exit;
  end;
  FView := AView;
  FFileName := AView.Buffer.FileName;
  FKind := AKind;
  FSession := TDpccPlaceholderSession.Create(ADocument, AOffset, AExpansion);
  for mField in ALinked do
  begin
    FSession.Link(mField);
  end;
  if not AExpansion.HasPlaceholders then
  begin
    Finish(True, 'keine Platzhalter');
    Exit;
  end;
  TDpccKeyHook.Add(FKeys);
  SelectCurrent;
end;

procedure TDpccEditorPlaceholders.Stop;
var
  mWasActive: Boolean;
begin
  mWasActive := Active;
  TDpccKeyHook.Remove(FKeys);
  FreeAndNil(FSession);
  FView := nil;
  FKind := TDpccPlaceholderKind.Template;
  FMirrorQueued := False;
  // Rahmen und Fußzeile verschwinden.
  if mWasActive then
  begin
    Invalidate;
  end;
end;

procedure TDpccEditorPlaceholders.Invalidate;
var
  mServices: INTACodeEditorServices;
begin
  if Supports(BorlandIDEServices, INTACodeEditorServices, mServices) then
  begin
    TDpccIdeEditorRefresh.InvalidateTop(mServices);
  end;
end;

function TDpccEditorPlaceholders.EditPos(const AText: string; AOffset: Integer): TOTAEditPos;
var
  mLine, mCharacter: Integer;
begin
  TDpccPlaceholderSession.Locate(AText, AOffset, mLine, mCharacter);
  Result.Line := mLine + 1;
  Result.Col := TLspSession.IndexToColumn(LineOf(AText, mLine), mCharacter, TDpccEditorBuffer.TabStops(FView.Buffer));
end;

function TDpccEditorPlaceholders.CursorOffset(const AText: string): Integer;
var
  mCursor: TOTAEditPos;
  mLineText: string;
begin
  mCursor := FView.CursorPos;
  mLineText := TDpccEditorBuffer.LineText(FView, mCursor.Line);
  Result := TDpccEditorBuffer.CharOffset(AText, mCursor.Line - 1,
    TLspSession.ColumnToIndex(mLineText, mCursor.Col, TDpccEditorBuffer.TabStops(FView.Buffer)));
end;

procedure TDpccEditorPlaceholders.MoveTo(AOffset: Integer);
begin
  FView.Block.Reset;
  FView.CursorPos := EditPos(FSession.Text, AOffset);
  FView.MoveViewToCursor;
  FView.Paint;
end;

procedure TDpccEditorPlaceholders.SelectCurrent;
var
  mField: TDpccPlaceholderField;
begin
  mField := FSession.Current;
  if mField.Length = 0 then
  begin
    MoveTo(mField.Start);
  end
  else
  begin
    // Wie Auswahl erweitern (#399): Anfang markieren, Cursor ans Ende, Ende markieren. Tippen ersetzt die Vorgabe.
    FView.Block.Style := btNonInclusive;
    FView.CursorPos := EditPos(FSession.Text, mField.Start);
    FView.Block.BeginBlock;
    FView.CursorPos := EditPos(FSession.Text, mField.Stop);
    FView.Block.EndBlock;
    FView.MoveViewToCursor;
    FView.Paint;
  end;
  if (FKind = TDpccPlaceholderKind.Arguments) and Assigned(FOnSelected) and (FSession.CurrentNumber > 0) then
  begin
    FOnSelected(FSession.CurrentNumber);
  end;
end;

procedure TDpccEditorPlaceholders.Finish(AToEnd: Boolean; const AReason: string);
var
  mEnd: TOTAEditPos;
  mText, mCursor: string;
begin
  if (FSession <> nil) and (FView <> nil) then
  begin
    // Nur der Cursor bewegt sich. Kein Schreiber, kein Undo und kein Redo: Der Text bleibt, wie er im Puffer steht
    // (siehe Kopf der Unit).
    mCursor := 'Cursor bleibt';
    if AToEnd then
    begin
      MoveTo(FSession.FinalOffset);
      mEnd := EditPos(FSession.Text, FSession.FinalOffset);
      mCursor := Format('Cursor an die Endposition (Zeile %d, Spalte %d)', [Integer(mEnd.Line), Integer(mEnd.Col)]);
    end;
    // Ablaufprotokoll (LOG1): Die Zeile belegt, dass das Ende den Text nicht angefasst hat.
    if TDpccFlow.Enabled and (FView.Buffer <> nil) then
    begin
      mText := TDpccEditorBuffer.Text(FView.Buffer);
      TDpccFlow.Step(TDpccFlow.Current(TDpccFlowArea.Completion), TDpccFlowArea.Completion,
        Format('Platzhalter-Modus beendet (%s): %s; nichts geschrieben, Puffer %d Zeichen, wie in der Sitzung: %s',
        [AReason, mCursor, Integer(Length(mText)), TDpccFlow.YesNo(mText = FSession.Text)]));
    end;
  end;
  Stop;
end;

function TDpccEditorPlaceholders.WantsKey(AKey: Word; AShift: TShiftState): Boolean;
begin
  Result := Active and ((AKey = VK_TAB) and ((AShift = []) or (AShift = [ssShift])) or
    ((AKey = VK_ESCAPE) or (AKey = VK_RETURN)) and (AShift = []));
end;

procedure TDpccEditorPlaceholders.HandleKey(AKey: Word; AShift: TShiftState);
begin
  if not Active then
  begin
    Exit;
  end;
  // Vor dem Springen noch ausstehende Angleichungen schreiben.
  ApplyMirrors;
  if not Active then
  begin
    Exit;
  end;
  case AKey of
    VK_TAB:
      if AShift = [ssShift] then
      begin
        FSession.Previous;
        SelectCurrent;
      end
      else if FSession.Next then
      begin
        SelectCurrent;
      end
      else
      begin
        Finish(True, 'Tab nach dem letzten Platzhalter');
      end;
    VK_RETURN:
      Finish(True, 'Enter');
    VK_ESCAPE:
      Finish(False, 'Esc');
  end;
  if Active then
  begin
    Invalidate;
  end;
end;

procedure TDpccEditorPlaceholders.EditorModified(const AView: IOTAEditView);
begin
  if FApplying or not Active or (AView = nil) or (AView.Buffer = nil) or
    not SameText(AView.Buffer.FileName, FFileName) then
  begin
    Exit;
  end;
  if not FSession.Update(TDpccEditorBuffer.Text(AView.Buffer)) then
  begin
    Stop;
    Exit;
  end;
  if (Length(FSession.MirrorEdits) > 0) and not FMirrorQueued then
  begin
    FMirrorQueued := True;
    // Nicht im Benachrichtigungsaufruf selbst schreiben, sondern gleich danach.
    TDpccMainThread.ForceQueue(TDpccFeature.Completion,
      procedure
      begin
        try
          ApplyMirrors;
        except
          on E: Exception do
          begin
            Stop;
            TDpccGuard.Report(TDpccFeature.Completion, E);
          end;
        end;
      end);
  end;
end;

procedure TDpccEditorPlaceholders.BeginOwnEdit;
begin
  if Active then
  begin
    FApplying := True;
  end;
end;

procedure TDpccEditorPlaceholders.EndOwnEdit(const AView: IOTAEditView; const ABefore: TDpccPlaceholderEdits);
var
  mIndex: Integer;
begin
  FApplying := False;
  if not Active then
  begin
    Exit;
  end;
  // Rückwärts, damit die Offsets der früheren Änderungen gelten.
  for mIndex := High(ABefore) downto 0 do
  begin
    if not FSession.ReplacedBefore(ABefore[mIndex]) then
    begin
      Stop;
      Exit;
    end;
  end;
  // Der Rest der Änderung liegt im aktuellen Platzhalter, sonst endet der Modus wie bisher.
  EditorModified(AView);
  if Active then
  begin
    Invalidate;
  end;
end;

procedure TDpccEditorPlaceholders.ApplyMirrors;
var
  mEdits: TDpccPlaceholderEdits;
  mEdit: TDpccPlaceholderEdit;
  mText: string;
  mWriter: IOTAEditWriter;
  mCursor, mShift: Integer;
begin
  FMirrorQueued := False;
  if not Active or (FView = nil) or (FView.Buffer = nil) then
  begin
    Exit;
  end;
  mText := TDpccEditorBuffer.Text(FView.Buffer);
  if not FSession.Update(mText) then
  begin
    Stop;
    Exit;
  end;
  mEdits := FSession.MirrorEdits;
  if Length(mEdits) = 0 then
  begin
    Exit;
  end;
  mCursor := CursorOffset(mText);
  mShift := 0;
  FApplying := True;
  try
    // Ein Schreiber schreibt nur vorwärts; die Änderungen sind aufsteigend.
    mWriter := FView.Buffer.CreateUndoableWriter;
    for mEdit in mEdits do
    begin
      mWriter.CopyTo(ByteOffset(mText, mEdit.Start));
      mWriter.DeleteTo(ByteOffset(mText, mEdit.Stop));
      mWriter.Insert(PAnsiChar(UTF8Encode(mEdit.Text)));
      if mEdit.Stop <= mCursor then
      begin
        Inc(mShift, Length(mEdit.Text) - (mEdit.Stop - mEdit.Start));
      end;
    end;
    mWriter := nil;
  finally
    FApplying := False;
  end;
  FSession.Applied(mEdits);
  // Der Cursor bleibt an seiner Stelle im Text, auch wenn davor ein verknüpfter Platzhalter wuchs.
  FView.CursorPos := EditPos(FSession.Text, mCursor + mShift);
  FView.Paint;
end;

/// <summary>ALine, wie der Editor sie zeigt: Tabs bis zur nächsten Tabstelle als Leerzeichen, ohne #13 (wie
/// TDpccPairs.DisplayLine; seit Rückbau R6 hier, ohne die Klammerpaare). Tabstellen nach den Editoroptionen, auch
/// unregelmäßig (TDpccTabStops).</summary>
function DisplayLine(const ALine: string; const ATabStops: TDpccTabStops): string;
var
  mBuilder: TStringBuilder;
  mCh: Char;
begin
  mBuilder := TStringBuilder.Create;
  try
    for mCh in ALine do
    begin
      if mCh = #9 then
      begin
        // Das nächste Zeichen steht in Spalte Length + 1; bis zur nächsten Tabstelle auffüllen.
        mBuilder.Append(' ', ATabStops.NextStop(mBuilder.Length + 1) - (mBuilder.Length + 1));
      end
      else if mCh <> #13 then
      begin
        mBuilder.Append(mCh);
      end;
    end;
    Result := mBuilder.ToString;
  finally
    mBuilder.Free;
  end;
end;

/// <summary>Editorspalte (1-basiert) zum Zeichenindex (0-basiert) in ALine; Tabs aufgelöst.</summary>
function ColumnOf(const ALine: string; ACharacter: Integer; const ATabStops: TDpccTabStops): Integer;
begin
  Result := Length(DisplayLine(Copy(ALine, 1, Max(0, ACharacter)), ATabStops)) + 1;
end;

/// <summary>Zeichnet PaintLine für AContext: Modus läuft, Ansicht mit Puffer, Datei des Modus.</summary>
function PaintsLine(ASession: TDpccPlaceholderSession; const AFileName: string;
  const AContext: INTACodeEditorPaintContext): Boolean;
begin
  Result := (ASession <> nil) and (AContext <> nil) and (AContext.LineState <> nil) and (AContext.EditView <> nil);
  Result := Result and (AContext.EditView.Buffer <> nil) and SameText(AContext.FileName, AFileName);
end;

type
  /// <summary>Rahmen und Fußzeile der Platzhalter in einer Editorzeile (PaintLine).</summary>
  TPlaceholderPaint = record
    Session: TDpccPlaceholderSession;
    Context: INTACodeEditorPaintContext;
    Area: TRect;
    Colors: TDpccColors;
    /// <summary>Rahmen des aktuellen Platzhalters nach der Stufe der Darstellung (Look.PlaceholderFrame, LOOK1).
    /// </summary>
    CurrentFrame: TDpccColor;
    DC: HDC;
    /// <summary>Zeile (0-basiert) und ihr Text im Modell.</summary>
    Line: Integer;
    Text: string;
    /// <summary>Tabulatorpositionen der Ansicht (TDpccEditorBuffer.TabStops).</summary>
    TabStops: TDpccTabStops;
    /// <summary>Entspricht die Zeile im Editor dem Stand des Modells?</summary>
    function Matches: Boolean;
    /// <summary>Linker Rand des Zeichens ACharacter (0-basiert) der Zeile in Pixeln.</summary>
    function Pixel(ACharacter: Integer): Integer;
    /// <summary>Aktueller Platzhalter durchgezogen, verknüpfte gestrichelt, die übrigen gepunktet.</summary>
    procedure Frame(const AField, ACurrent: TDpccPlaceholderField);
    procedure Frames;
    /// <summary>Fußzeile hinter der Zeile des aktuellen Platzhalters.</summary>
    procedure Footer;
  end;

{ TPlaceholderPaint }

function TPlaceholderPaint.Matches: Boolean;
begin
  Result := TrimRight(DisplayLine(Context.LineState.Text, TabStops)) =
    TrimRight(DisplayLine(Text, TabStops));
end;

function TPlaceholderPaint.Pixel(ACharacter: Integer): Integer;
begin
  Result := Context.EditorState.GetCharacterPosPx(ColumnOf(Text, ACharacter, TabStops), Context.EditorLineNum).Left;
end;

procedure TPlaceholderPaint.Frame(const AField, ACurrent: TDpccPlaceholderField);
var
  mStartLine, mStartChar, mEndLine, mEndChar, mLeft, mRight, mPenStyle: Integer;
  mColor: TColor;
  mPen, mOldPen: HGDIOBJ;
begin
  TDpccPlaceholderSession.Locate(Session.Text, AField.Start, mStartLine, mStartChar);
  TDpccPlaceholderSession.Locate(Session.Text, AField.Stop, mEndLine, mEndChar);
  if mStartLine <> Line then
  begin
    Exit;
  end;
  if mEndLine <> Line then
  begin
    mEndChar := Length(Text);
  end;
  mLeft := Pixel(mStartChar) - 1;
  mRight := Max(Pixel(mEndChar) + 1, mLeft + 2);
  if (AField.Start = ACurrent.Start) and (AField.Number = ACurrent.Number) then
  begin
    mPenStyle := PS_SOLID;
    mColor := TColor(CurrentFrame);
  end
  else if AField.Number = ACurrent.Number then
  begin
    mPenStyle := PS_DASH;
    mColor := TColor(Colors.Muted);
  end
  else
  begin
    mPenStyle := PS_DOT;
    mColor := TColor(Colors.Muted);
  end;
  mPen := CreatePen(mPenStyle, 1, ColorToRGB(mColor));
  mOldPen := SelectObject(DC, mPen);
  try
    Winapi.Windows.Rectangle(DC, mLeft, Area.Top, mRight, Area.Bottom);
  finally
    SelectObject(DC, mOldPen);
    DeleteObject(mPen);
  end;
end;

procedure TPlaceholderPaint.Frames;
var
  mField, mCurrent: TDpccPlaceholderField;
  mOldBrush: HGDIOBJ;
begin
  mCurrent := Session.Current;
  mOldBrush := SelectObject(DC, GetStockObject(NULL_BRUSH));
  for mField in Session.Fields do
  begin
    Frame(mField, mCurrent);
  end;
  SelectObject(DC, mOldBrush);
end;

procedure TPlaceholderPaint.Footer;
var
  mStartLine, mStartChar, mLeft: Integer;
  mHint: string;
  mOldFont: TColor;
  mOldBrushStyle: TBrushStyle;
begin
  TDpccPlaceholderSession.Locate(Session.Text, Session.Current.Start, mStartLine, mStartChar);
  if mStartLine <> Line then
  begin
    Exit;
  end;
  mHint := Format(TDpccCompletionStrings.Text(TDpccCompletionTextId.PlaceholderFooter), [Session.Position,
    Session.Count]);
  mLeft := Context.EditorState.GetCharacterPosPx(Length(DisplayLine(Text, TabStops)) + 4,
    Context.EditorLineNum).Left;
  mOldFont := Context.Canvas.Font.Color;
  mOldBrushStyle := Context.Canvas.Brush.Style;
  try
    Context.Canvas.Font.Color := TColor(Colors.Muted);
    Context.Canvas.Brush.Style := bsClear;
    Context.Canvas.TextOut(mLeft, Area.Top, mHint);
  finally
    Context.Canvas.Font.Color := mOldFont;
    Context.Canvas.Brush.Style := mOldBrushStyle;
  end;
end;

procedure TDpccEditorPlaceholders.PaintLine(const Rect: TRect; const Stage: TPaintLineStage;
  const BeforeEvent: Boolean; var AllowDefaultPainting: Boolean; const Context: INTACodeEditorPaintContext);
var
  mPaint: TPlaceholderPaint;
  mLook: TDpccLook;
  mSaved: Integer;
begin
  if BeforeEvent or (Stage <> plsEndPaint) or not PaintsLine(FSession, FFileName, Context) then
  begin
    Exit;
  end;
  try
    mPaint.Session := FSession;
    mPaint.Context := Context;
    mPaint.Area := Rect;
    mPaint.Line := Context.LogicalLineNum - 1;
    mPaint.Text := LineOf(FSession.Text, mPaint.Line);
    mPaint.TabStops := TDpccEditorBuffer.TabStops(Context.EditView.Buffer);
    if not mPaint.Matches then
    begin
      Exit;
    end;
    // Farben des Editors (ListColors) in der eingestellten Stufe; Look.Colors sind die ListColors.
    mLook := TDpccIdeStyle.Look;
    mPaint.Colors := mLook.Colors;
    mPaint.CurrentFrame := mLook.PlaceholderFrame;
    mPaint.DC := Context.Canvas.Handle;
    mSaved := SaveDC(mPaint.DC);
    try
      mPaint.Frames;
      mPaint.Footer;
    finally
      RestoreDC(mPaint.DC, mSaved);
    end;
  except
    // Zeichnen darf die IDE nie stören.
    on E: Exception do
      TDpccGuard.Report(TDpccFeature.Completion, E);
  end;
end;

end.
