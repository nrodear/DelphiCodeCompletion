unit dpcc.IDE.Completion.EditorCommit;

// Vervollständigung im Editor (#410), Stufe Übernehmen: ein Undo-Schritt (CreateUndoableWriter) für Name,
// uses-Ergänzung und weitere Änderungen des Eintrags, Klammern (#430), Befehl des Eintrags (#473); Einträge mit
// Platzhaltern (#51) mit Einrückung der Zeile und Platzhalter-Modus (dpcc.IDE.Completion.Placeholders). Kette:
// dpcc.IDE.Completion.EditorState.
// Befehl des Eintrags (perf1): läuft im Hintergrund über die Serverquelle (IDpccCompletionCommandRunner, Shutdown der
// Quellen wartet darauf); Antwort und Fehler kommen im Hauptthread nur ins Diagnoselog. Vorher wartete das
// Übernehmen bis zu 3 s im Hauptthread auf die Antwort.
// Argumente vorbelegen (K2, Schritt 4a, Schalter ArgumentPlaceholders, bei jedem Übernehmen frisch gelesen): Hat das
// Übernehmen "Name(|)" gesetzt, gleicht RequestArguments den Puffer wie der Parameter-Hint im Hauptthread mit dem
// Server ab und fragt dpcc/callArguments an der Stelle zwischen den Klammern (IDpccCompletionArguments, wartet nie).
// Die Antwort setzt ArgumentsArrived nur ein, wenn sich seither nichts geändert hat (TDpccArgumentSpot.Check): Die
// automatische ")" wird zu Platzhaltern, ")" und Endposition dahinter, der Platzhalter-Modus startet, die Verfolgung
// der ")" (#430) endet. Sein Ende schreibt nichts (dpcc.IDE.Completion.Placeholders): Strg+Z nimmt Name, Klammern und
// Argumente in den Schritten der IDE zurück. Sonst still verworfen, der Grund steht im Diagnoselog.
// Schritt 4b: Die Sitzung hat die Art Arguments (TDpccPlaceholderKind): Tippen im Platzhalter öffnet die Liste, ein
// Esc im Hint beendet sie mit. Gleich nach dem Start fordert ReopenSignature den Parameter-Hint erneut an, damit er
// offen ist und den Parameter des ersten Platzhalters zeigt; Tab lässt ihn über seinen Abgleich (Recheck) folgen.
// Übernimmt man im Platzhalter eine Routine, gibt es keine verschachtelte Vorbelegung (TDpccArgumentSpot.Check:
// Platzhalter-Modus läuft schon); "Name(|)" liegt dann im Feld, und die Sitzung läuft weiter, solange alle
// Änderungen im Feld liegen (TDpccPlaceholderSession.Update), sonst endet sie ohne Zusammenfassen.
// Einfügen oder Ersetzen (TCompletionRest, Regel wie Zed replace_suffix): Steht rechts vom Cursor noch ein Teil des
// Bezeichners, ersetzt das Übernehmen ihn nur, wenn der Eintrag mit ihm endet (Name, Einfügetext oder Text des
// textEdit, Groß-/Kleinschreibung egal: "Fo|Bar" + FooBar → "FooBar"); sonst fügt es nur ein, und der Rest bleibt
// stehen ("Fo|Bar" + Format → "Format|Bar", ohne Klammern: TDpccParentheses.Wanted). Reicht das textEdit des Servers
// selbst weiter, gilt sein Bereich (der Server wendet dieselbe Regel an). Bis 12.12.2026 ersetzte es immer das ganze
// Wort.

interface

uses
  ToolsAPI,
  dpcc.Core.Completion.Contract,
  dpcc.Core.Completion.Internals.Async,
  dpcc.Core.Completion.Parentheses,
  dpcc.Core.Completion.Placeholders,
  dpcc.IDE.Completion.EditorOpen;

type
  TDpccEditorCompletionCommit = class(TDpccEditorCompletionOpen)
  private
    // Späte Antworten auf dpcc/callArguments (K2) nur, solange dieses Objekt lebt.
    FArgumentsAlive: TDpccAliveToken;
    FArgumentsAliveRef: IInterface;
  protected
    procedure Commit(const AItem: TDpccCompletionItem);
    /// <summary>Setzt den Text mit Platzhaltern von AItem statt des Worts bis AEnd (0-basiert) ein.</summary>
    procedure CommitPlaceholders(const AView: IOTAEditView; const AItem: TDpccCompletionItem; const AText,
      ALineText: string; ALine, AEnd: Integer);
    /// <summary>Leerraum, den der Editor am Zeilenende vor dem Wort der Liste entfernt hat (FOpen.Lost,
    /// TDpccCloseRules.TrailingBlanks): Das Übernehmen in Zeile ALine (ab 1) setzt ihn wieder vor den Eintrag. ''
    /// ohne solchen Leerraum oder wenn der Bereich des Eintrags (textEdit) in einer anderen Zeile oder vor dem
    /// Wortanfang beginnt: Dann lag der Leerraum im ersetzten Bereich.</summary>
    function LostBlanks(const AItem: TDpccCompletionItem; ALine: Integer): string;
    /// <summary>Befehl des Eintrags nach dem Übernehmen (#473): workspace/executeCommand; die Änderungen des
    /// Servers kommen danach über workspace/applyEdit.</summary>
    procedure RunCommand(const AItem: TDpccCompletionItem);
    /// <summary>Die automatische ")" (#430) an ARemoveAt (Zeichen in ihrer Zeile) entfernen.</summary>
    procedure SkipAutoParen(const AView: IOTAEditView; ARemoveAt: Integer);
  private
    /// <summary>Freigabe absichern (#489): nach dem ";" der Zeile eines übernommenen Konstruktors anbieten.
    /// </summary>
    procedure WatchGuard(const AView: IOTAEditView; const AItem: TDpccCompletionItem; const ALineText: string);
    /// <summary>Die ")" steht direkt hinter dem Cursor (#430): ihre Lage verfolgen und den Hint öffnen.</summary>
    procedure WatchAutoParen(const AView: IOTAEditView);
    /// <summary>Code-Vorlage der IDE (T3), das getippte Wort ist schon entfernt: gleich nach dem Übernehmen die
    /// Vorlage über die IDE an der Cursorstelle einsetzen; scheitert das, ihren Code mit den eigenen Platzhaltern.
    /// </summary>
    procedure InsertTemplate(const AView: IOTAEditView; const AItem: TDpccCompletionItem);
    /// <summary>Argumente vorbelegen (K2): Nach "Name(|)" den Platzhaltertext beim Server anfragen, ohne zu warten.
    /// ABefore: Puffertext vor dem Übernehmen.</summary>
    procedure RequestArguments(const AView: IOTAEditView; const AItem: TDpccCompletionItem; const ABefore: string);
    /// <summary>Antwort im Hauptthread: einsetzen, wenn sich seit dem Übernehmen nichts geändert hat, sonst
    /// verwerfen.</summary>
    procedure ArgumentsArrived(const AView: IOTAEditView; const ABefore: string; const ASpot: TDpccArgumentSpot;
      const ASnippet: string; const ADeclarable: TArray<Integer>);
    /// <summary>Ein Platzhalter vorbelegter Argumente wurde markiert (TDpccEditorPlaceholders.OnSelected): Lässt sich
    /// sein Parametername als lokale Variable anlegen (FDeclarable), öffnet gleich danach die Liste, in der ganz oben
    /// „var Name: Typ anlegen“ steht; je Platzhalter einmal.</summary>
    procedure PlaceholderSelected(ANumber: Integer);
    /// <summary>Zusatzänderungen von AItem, die Commit schreibt, als Zeichen-Offsets in AText (aufsteigend); für
    /// den Platzhalter-Modus, wenn ein Eintrag in einem Platzhalter übernommen wird.</summary>
    function OutsideEdits(const AItem: TDpccCompletionItem; const AText: string): TDpccPlaceholderEdits;
    /// <summary>Nach dem Einsetzen der Argumente (K2, Schritt 4b): den Parameter-Hint gleich danach erneut anfordern,
    /// damit er offen ist und den Parameter des ersten Platzhalters zeigt.</summary>
    procedure ReopenSignature;
  public
    destructor Destroy; override;
    /// <summary>Platzhalter-Modus für schon eingesetzten Text, etwa ein ///-Gerüst (#88). ABefore: Puffertext vor
    /// dem Einsetzen (vom Modus nicht mehr genutzt), AOffset: Anfang des Texts im Puffer (Zeichen), AKind: Art der
    /// Sitzung (K2: Arguments nur für vorbelegte Argumente).</summary>
    procedure StartPlaceholders(const AView: IOTAEditView; const ABefore: string; AOffset: Integer;
      const AExpansion: TDpccPlaceholderExpansion; AKind: TDpccPlaceholderKind = TDpccPlaceholderKind.Template);
  end;

implementation

uses
  System.SysUtils,
  System.Math,
  System.Generics.Collections,
  System.Generics.Defaults,
  dpcc.Core.Diagnostics.MainThread,
  dpcc.Core.Diagnostics.Guard,
  dpcc.Core.Diagnostics.Hangs,
  dpcc.Core.Completion.Matching,
  dpcc.Core.Completion.Providers.Server,
  dpcc.Core.Completion.Templates,
  dpcc.Core.Lsp.Client,
  dpcc.Core.Lsp.Session,
  dpcc.Core.Settings.CompletionView,
  dpcc.IDE.Foundation.Settings,
  dpcc.IDE.Foundation.EditorBuffer,
  dpcc.IDE.Completion.EditorState,
  dpcc.IDE.Completion.Templates,
  dpcc.Common.Lsp.CompletionRest,
  dpcc.Text.Lines;

const
  /// <summary>Wartezeit des Hintergrund-Threads auf den Befehl eines Eintrags (#473); der Server antwortet, bevor er
  /// applyEdit schickt.</summary>
  cCommandTimeoutMs = 3000;
  /// <summary>Stelle des Cursors im Einfügetext.</summary>
  cCaretMarker = '$0';

type
  TPendingEdit = record
    Start: Integer;
    Stop: Integer;
    Text: string;
    IsWord: Boolean;
    /// <summary>Stelle des entfernten "$0" in Text (ab 1) bei Zusatzänderungen (#472); 0 ohne.</summary>
    Marker: Integer;
    /// <summary>Verknüpfte Platzhalter in Text (#473), Offsets ab dem Anfang von Text.</summary>
    Stops: TArray<TDpccPlaceholderStop>;
    /// <summary>Zeichenoffsets von Start und Stop im Text vor dem Einsetzen.</summary>
    CharStart: Integer;
    CharStop: Integer;
  end;

  /// <summary>Ein Übernehmen (ohne Platzhalter): Text, Änderungen und Lage des Cursors danach.</summary>
  TCommitRun = record
    Owner: TDpccEditorCompletionCommit;
    Item: TDpccCompletionItem;
    View: IOTAEditView;
    /// <summary>Puffertext und Zeile des Cursors vor dem Übernehmen.</summary>
    Text: string;
    LineText: string;
    Cursor: TOTAEditPos;
    /// <summary>Ende des ersetzten Bereichs in der Zeile (0-basiert): hinter dem Rest des Bezeichners, wenn der
    /// Eintrag mit ihm endet (TCompletionRest.ReplaceEnd), sonst der Cursor.</summary>
    Character: Integer;
    NewText: string;
    /// <summary>Stelle des entfernten "$0" in NewText (ab 1); 0 ohne.</summary>
    CaretMarker: Integer;
    AutoParen: Boolean;
    /// <summary>Cursor danach als Byteoffset im Puffer; -1 ohne.</summary>
    CursorByte: Integer;
    class function Create(AOwner: TDpccEditorCompletionCommit; const AView: IOTAEditView;
      const AItem: TDpccCompletionItem): TCommitRun; static;
    procedure PrepareText;
    function WordEdit: TPendingEdit;
    function ExtraEdit(const ATextEdit: TDpccTextEdit): TPendingEdit;
    procedure AddEdits(AEdits: TList<TPendingEdit>);
    procedure TrackCursor(const AEdit: TPendingEdit; AShift: Integer; var ABodyByte: Integer);
    procedure Write;
    procedure PlaceCursor;
  end;

  /// <summary>Einen Eintrag mit Platzhaltern einsetzen (#51): Änderungen, verknüpfte Platzhalter und Verschiebung
  /// davor.</summary>
  TPlaceholderRun = record
    Item: TDpccCompletionItem;
    Text: string;
    LineBreak: string;
    /// <summary>Anfang des eingesetzten Texts im Text vor dem Einsetzen (Zeichen).</summary>
    StartChar: Integer;
    /// <summary>Verschiebung des eingesetzten Texts durch davor liegende Zusatzänderungen (Zeichen).</summary>
    CharShift: Integer;
    Fields: TArray<TDpccPlaceholderField>;
    function MainEdit(const AExpansion: TDpccPlaceholderExpansion; ALine, AWordStart, AEnd: Integer): TPendingEdit;
    function ExtraEdit(const ATextEdit: TDpccTextEdit): TPendingEdit;
    procedure AddEdits(AEdits: TList<TPendingEdit>; const AMain: TPendingEdit);
    procedure Write(const AView: IOTAEditView; AEdits: TList<TPendingEdit>);
  end;

function ByStart(const A, B: TPendingEdit): Integer;
begin
  Result := A.Start - B.Start;
end;

/// <summary>Texte, mit denen der Rest rechts vom Cursor verglichen wird (TCompletionRest.ReplaceEnd): Name des
/// Eintrags, Einfügetext ohne "$0" und Text seines textEdit.</summary>
function ProposalsOf(const AItem: TDpccCompletionItem): TArray<string>;
begin
  Result := [AItem.Name, StringReplace(AItem.InsertText, cCaretMarker, '', [rfReplaceAll])];
  if AItem.HasTextEdit then
  begin
    Result := Result + [AItem.TextEdit.NewText];
  end;
end;

/// <summary>Byte-Länge von AText in UTF-8.</summary>
function Utf8Length(const AText: string): Integer;
begin
  Result := Length(UTF8Encode(AText));
end;

/// <summary>Schreibt AEdits aufsteigend; ein Schreiber = ein Undo-Schritt, er schreibt nur vorwärts.</summary>
procedure WriteEdit(const AWriter: IOTAEditWriter; const AEdit: TPendingEdit);
begin
  AWriter.CopyTo(AEdit.Start);
  AWriter.DeleteTo(AEdit.Stop);
  AWriter.Insert(PAnsiChar(UTF8Encode(AEdit.Text)));
end;

{ TCommitRun }

class function TCommitRun.Create(AOwner: TDpccEditorCompletionCommit; const AView: IOTAEditView;
  const AItem: TDpccCompletionItem): TCommitRun;
begin
  Result := Default(TCommitRun);
  Result.Owner := AOwner;
  Result.Item := AItem;
  Result.View := AView;
  Result.CursorByte := -1;
  Result.Text := TDpccEditorBuffer.Text(AView.Buffer);
  Result.Cursor := AView.CursorPos;
  Result.LineText := TDpccEditorBuffer.LineText(AView, Result.Cursor.Line);
  Result.Character := TLspSession.ColumnToIndex(Result.LineText, Result.Cursor.Col,
    TDpccEditorBuffer.TabStops(AView.Buffer));
  // Über ein Commit-Zeichen: Das Wort endet davor, das Zeichen bleibt stehen.
  if AOwner.FCommitChar.WordEnd >= 0 then
  begin
    Result.Character := AOwner.FCommitChar.WordEnd;
  end
  else
  begin
    // Mitten im Wort: den Rest nur ersetzen, wenn der Eintrag mit ihm endet ("TStringL|ist" + TStringList); sonst
    // bleibt er stehen ("Fo|Bar" + Format → "Format|Bar").
    Result.Character := TCompletionRest.ReplaceEnd(Result.LineText, Result.Character, ProposalsOf(AItem));
  end;
end;

procedure TCommitRun.PrepareText;
var
  mWordStart: Integer;
  mNextChar: Char;
begin
  NewText := Item.InsertText;
  if NewText = '' then
  begin
    NewText := Item.Name;
  end;
  // Schreibweise (#433, fest an seit OPT1): abgeschaltet bliebe das Getippte, nur der Rest käme dazu.
  mWordStart := Owner.FOpen.WordStart;
  if (mWordStart >= 0) and (Character >= mWordStart) then
  begin
    NewText := TDpccCompletionMatcher.CommitText(Copy(LineText, mWordStart + 1, Character - mWordStart), NewText,
      TDpccFixedSettings.cFixCase);
  end;
  if Item.HasTextEdit then
  begin
    NewText := Item.TextEdit.NewText;
  end;
  // Klammern (#430): Methode mit Parametern, nicht über ein Commit-Zeichen, keine "(" dahinter und kein stehen
  // gebliebener Rest des Bezeichners; dann öffnet Commit auch den Parameter-Hint (WatchAutoParen).
  mNextChar := #0;
  if Character < Length(LineText) then
  begin
    mNextChar := LineText[Character + 1];
  end;
  AutoParen := TDpccParentheses.OnCommit(TDpccIdeSettings.Current.AutoParentheses, Owner.FCommitChar.WordEnd >= 0,
    Pos(cCaretMarker, NewText) > 0, Item.HasTextEdit, Item.Kind in [TDpccItemKind.Method, TDpccItemKind.Function_,
    TDpccItemKind.Procedure_, TDpccItemKind.Constructor_], Item.HasParameters, mNextChar);
  if AutoParen then
  begin
    NewText := NewText + '(' + cCaretMarker + ')';
  end;
  // Leerraum, den der Editor am Zeilenende vor dem Wort entfernt hat: wieder vor den Eintrag ("test := True").
  NewText := Owner.LostBlanks(Item, Cursor.Line) + NewText;
  // "$0" im Einfügetext (XMLDoc-Tags, #435, Klammern): dort steht der Cursor danach.
  CaretMarker := Pos(cCaretMarker, NewText);
  if CaretMarker > 0 then
  begin
    Delete(NewText, CaretMarker, Length(cCaretMarker));
  end;
end;

function TCommitRun.WordEdit: TPendingEdit;
begin
  Result := Default(TPendingEdit);
  // Das getippte Wort (samt passendem Rest rechts, TCommitRun.Create) durch den Eintrag ersetzen; mit textEdit ab
  // dessen Anfang (Postfix-Vorlagen, #188).
  if Item.HasTextEdit then
  begin
    Result.Start := TDpccEditorBuffer.ByteOffset(Text, Item.TextEdit.StartLine, Item.TextEdit.StartCharacter);
  end
  else
  begin
    Result.Start := TDpccEditorBuffer.ByteOffset(Text, Cursor.Line - 1, Owner.FOpen.WordStart);
  end;
  Result.Stop := TDpccEditorBuffer.ByteOffset(Text, Cursor.Line - 1, Character);
  // Reicht der textEdit über das Wort hinaus (Mengenklammer bis "]", #448), bis zu seinem Ende ersetzen.
  if Item.HasTextEdit then
  begin
    Result.Stop := Max(Result.Stop, TDpccEditorBuffer.ByteOffset(Text, Item.TextEdit.EndLine,
      Item.TextEdit.EndCharacter));
  end;
  Result.Text := NewText;
  Result.IsWord := True;
end;

function TCommitRun.ExtraEdit(const ATextEdit: TDpccTextEdit): TPendingEdit;
begin
  Result := Default(TPendingEdit);
  Result.Start := TDpccEditorBuffer.ByteOffset(Text, ATextEdit.StartLine, ATextEdit.StartCharacter);
  Result.Stop := TDpccEditorBuffer.ByteOffset(Text, ATextEdit.EndLine, ATextEdit.EndCharacter);
  Result.Text := ATextEdit.NewText;
  // "$0" im neuen Rumpf (#472): Dort steht der Cursor danach, sofern der Haupttext keinen hat.
  Result.Marker := Pos(cCaretMarker, Result.Text);
  if Result.Marker > 0 then
  begin
    Delete(Result.Text, Result.Marker, Length(cCaretMarker));
  end;
  if CaretMarker > 0 then
  begin
    Result.Marker := 0;
  end;
end;

procedure TCommitRun.AddEdits(AEdits: TList<TPendingEdit>);
var
  mTextEdit: TDpccTextEdit;
begin
  AEdits.Add(WordEdit);
  // uses-Ergänzung u. ä. (#180); abschaltbar auf der Optionsseite (ARG-046). Einträge, die Code erzeugen
  // (Methode anlegen, deklarieren), brauchen ihre Zusatzänderungen immer.
  if TDpccIdeSettings.Current.AutoUses or Item.IsAction then
  begin
    for mTextEdit in Item.AdditionalEdits do
    begin
      AEdits.Add(ExtraEdit(mTextEdit));
    end;
  end;
  AEdits.Sort(TComparer<TPendingEdit>.Construct(ByStart));
end;

procedure TCommitRun.TrackCursor(const AEdit: TPendingEdit; AShift: Integer; var ABodyByte: Integer);
begin
  if AEdit.IsWord then
  begin
    if CaretMarker > 0 then
    begin
      CursorByte := AEdit.Start + AShift + Utf8Length(Copy(AEdit.Text, 1, CaretMarker - 1));
    end
    else
    begin
      CursorByte := AEdit.Start + AShift + Utf8Length(AEdit.Text);
    end;
    if Owner.FCommitChar.WordEnd >= 0 then
    begin
      Inc(CursorByte, Owner.FCommitChar.SuffixBytes);
    end;
  end
  else if (AEdit.Marker > 0) and (ABodyByte < 0) then
  begin
    ABodyByte := AEdit.Start + AShift + Utf8Length(Copy(AEdit.Text, 1, AEdit.Marker - 1));
  end;
end;

procedure TCommitRun.Write;
var
  mEdits: TList<TPendingEdit>;
  mEdit: TPendingEdit;
  mWriter: IOTAEditWriter;
  mShift, mBodyByte: Integer;
begin
  mEdits := TList<TPendingEdit>.Create;
  try
    AddEdits(mEdits);
    mWriter := View.Buffer.CreateUndoableWriter;
    mShift := 0;
    mBodyByte := -1;
    for mEdit in mEdits do
    begin
      Owner.Log(Format('  Änderung Byte %d bis %d (Wortanfang %d, Zeile %d, Ende %d): %d Zeichen',
        [mEdit.Start, mEdit.Stop, Owner.FOpen.WordStart, Cursor.Line, Character, Length(mEdit.Text)]));
      WriteEdit(mWriter, mEdit);
      TrackCursor(mEdit, mShift, mBodyByte);
      Inc(mShift, Utf8Length(mEdit.Text) - (mEdit.Stop - mEdit.Start));
    end;
    mWriter := nil;
    if mBodyByte >= 0 then
    begin
      CursorByte := mBodyByte;
    end;
  finally
    mEdits.Free;
  end;
end;

procedure TCommitRun.PlaceCursor;
var
  mCursor: TOTAEditPos;
  mCharPos: TOTACharPos;
begin
  // Cursor hinter den übernommenen Namen.
  mCursor := Cursor;
  mCharPos := View.PosToCharPos(CursorByte);
  View.ConvertPos(False, mCursor, mCharPos);
  View.CursorPos := mCursor;
  View.MoveViewToCursor;
  View.Paint;
end;

{ TPlaceholderRun }

function TPlaceholderRun.MainEdit(const AExpansion: TDpccPlaceholderExpansion; ALine, AWordStart,
  AEnd: Integer): TPendingEdit;
begin
  Result := Default(TPendingEdit);
  Result.Start := TDpccEditorBuffer.ByteOffset(Text, ALine - 1, AWordStart);
  Result.Stop := TDpccEditorBuffer.ByteOffset(Text, ALine - 1, AEnd);
  Result.Text := AExpansion.Text;
  Result.IsWord := True;
  Result.CharStart := StartChar;
  Result.CharStop := TDpccEditorBuffer.CharOffset(Text, ALine - 1, AEnd);
  // Reicht der textEdit über das Wort hinaus (das ganze Literal, #473), bis zu seinem Ende ersetzen.
  if Item.HasTextEdit and (TDpccEditorBuffer.ByteOffset(Text, Item.TextEdit.EndLine,
    Item.TextEdit.EndCharacter) > Result.Stop) then
  begin
    Result.Stop := TDpccEditorBuffer.ByteOffset(Text, Item.TextEdit.EndLine, Item.TextEdit.EndCharacter);
    Result.CharStop := TDpccEditorBuffer.CharOffset(Text, Item.TextEdit.EndLine, Item.TextEdit.EndCharacter);
  end;
end;

function TPlaceholderRun.ExtraEdit(const ATextEdit: TDpccTextEdit): TPendingEdit;
var
  mLinked: TDpccPlaceholderExpansion;
begin
  Result := Default(TPendingEdit);
  Result.Start := TDpccEditorBuffer.ByteOffset(Text, ATextEdit.StartLine, ATextEdit.StartCharacter);
  Result.Stop := TDpccEditorBuffer.ByteOffset(Text, ATextEdit.EndLine, ATextEdit.EndCharacter);
  Result.CharStart := TDpccEditorBuffer.CharOffset(Text, ATextEdit.StartLine, ATextEdit.StartCharacter);
  Result.CharStop := TDpccEditorBuffer.CharOffset(Text, ATextEdit.EndLine, ATextEdit.EndCharacter);
  Result.Text := ATextEdit.NewText;
  // Verknüpfte Platzhalter (#473): ohne Einrückung, Zeilenumbrüche wie im Puffer.
  if Item.LinkedEdits then
  begin
    mLinked := TDpccPlaceholderText.Expand(ATextEdit.NewText, '', LineBreak);
    Result.Text := mLinked.Text;
    Result.Stops := mLinked.Stops;
  end;
end;

procedure TPlaceholderRun.AddEdits(AEdits: TList<TPendingEdit>; const AMain: TPendingEdit);
var
  mTextEdit: TDpccTextEdit;
  mEdit: TPendingEdit;
begin
  AEdits.Add(AMain);
  // Zusatzänderungen (etwa die Deklaration eines resourcestring, #473); davor liegende verschieben den Text.
  CharShift := 0;
  for mTextEdit in Item.AdditionalEdits do
  begin
    mEdit := ExtraEdit(mTextEdit);
    AEdits.Add(mEdit);
    if mEdit.Start < AMain.Start then
    begin
      Inc(CharShift, Length(mEdit.Text) - (mEdit.CharStop - mEdit.CharStart));
    end;
  end;
  AEdits.Sort(TComparer<TPendingEdit>.Construct(ByStart));
end;

procedure TPlaceholderRun.Write(const AView: IOTAEditView; AEdits: TList<TPendingEdit>);
var
  mWriter: IOTAEditWriter;
  mEdit: TPendingEdit;
  mStop: TDpccPlaceholderStop;
  mField: TDpccPlaceholderField;
  mShift: Integer;
begin
  // Ein Schreiber = ein Undo-Schritt für das Einsetzen; er schreibt nur vorwärts.
  mWriter := AView.Buffer.CreateUndoableWriter;
  Fields := nil;
  mShift := 0;
  for mEdit in AEdits do
  begin
    WriteEdit(mWriter, mEdit);
    // Lage der verknüpften Platzhalter im Text danach (Zeichen).
    for mStop in mEdit.Stops do
    begin
      mField.Number := mStop.Number;
      mField.Start := mEdit.CharStart + mShift + mStop.Start;
      mField.Length := mStop.Length;
      Fields := Fields + [mField];
    end;
    Inc(mShift, Length(mEdit.Text) - (mEdit.CharStop - mEdit.CharStart));
  end;
end;

{ TDpccEditorCompletionCommit }

destructor TDpccEditorCompletionCommit.Destroy;
begin
  // Späte Antworten auf dpcc/callArguments (K2) laufen ab hier ins Leere.
  if FArgumentsAlive <> nil then
  begin
    FArgumentsAlive.Alive := False;
  end;
  FArgumentsAliveRef := nil;
  inherited;
end;

procedure TDpccEditorCompletionCommit.Commit(const AItem: TDpccCompletionItem);
var
  mRun: TCommitRun;
  mActivity: IInterface;
  mOutside: TDpccPlaceholderEdits;
  mInPlaceholders: Boolean;
begin
  mActivity := TDpccActivity.Scope('Eintrag übernehmen');
  if (FOpen.View = nil) or (FOpen.View.Buffer = nil) then
  begin
    Exit;
  end;
  // Das Übernehmen schreibt in die Zeile; auch ein einzelnes ergänztes Zeichen ist kein Tippen (L5).
  FTyping.Reset;
  mRun := TCommitRun.Create(Self, FOpen.View, AItem);
  // Code-Vorlage der IDE (T3): nur mit Enter, Tab oder Doppelklick; ein Commit-Zeichen lässt das Getippte stehen.
  if AItem.CodeTemplate <> '' then
  begin
    if FCommitChar.WordEnd < 0 then
    begin
      // Am Zeilenende entfernter Leerraum vor dem Wort kommt zurück; die Vorlage steht dann dahinter.
      mRun.NewText := LostBlanks(AItem, mRun.Cursor.Line);
      FOpen.Lost := '';
      mRun.CaretMarker := 0;
      mRun.Write;
      if mRun.CursorByte >= 0 then
      begin
        mRun.PlaceCursor;
      end;
      InsertTemplate(mRun.View, AItem);
    end;
    ActiveChanged;
    Exit;
  end;
  // Eintrag mit Platzhaltern (#51): eigener Weg mit Einrückung und Platzhalter-Modus.
  if AItem.PlaceholderText <> '' then
  begin
    CommitPlaceholders(mRun.View, AItem, mRun.Text, mRun.LineText, mRun.Cursor.Line, mRun.Character);
    ActiveChanged;
    Exit;
  end;
  mRun.PrepareText;
  // Im Platzhalter-Modus (vorbelegte Argumente): Zusatzänderungen vor den Platzhaltern beenden ihn nicht, etwa die
  // Deklaration aus „var Name: Typ anlegen“; die Platzhalter rücken mit.
  mOutside := nil;
  mInPlaceholders := PlaceholdersActive;
  if mInPlaceholders then
  begin
    mOutside := OutsideEdits(AItem, mRun.Text);
    mInPlaceholders := Length(mOutside) > 0;
  end;
  if mInPlaceholders then
  begin
    FPlaceholders.BeginOwnEdit;
  end;
  try
    mRun.Write;
  finally
    if mInPlaceholders then
    begin
      FPlaceholders.EndOwnEdit(mRun.View, mOutside);
    end;
  end;
  if mRun.CursorByte >= 0 then
  begin
    mRun.PlaceCursor;
    // Die Zeile des Aufrufs ist nach unten gerückt: Der Parameter-Hint setzt sich neu an die Schreibmarke.
    if mInPlaceholders and PlaceholdersActive then
    begin
      ReopenSignature;
    end;
    if mRun.AutoParen then
    begin
      WatchAutoParen(mRun.View);
      // Argumente vorbelegen (K2): nur nach automatisch gesetzten Klammern; Schalter frisch gelesen.
      if TDpccIdeSettings.Current.ArgumentPlaceholders then
      begin
        RequestArguments(mRun.View, AItem, mRun.Text);
      end;
    end;
  end;
  Log(Format('Übernommen: %d Zeichen (%d weitere Änderungen)', [Length(AItem.Name), Length(AItem.AdditionalEdits)]));
  WatchGuard(mRun.View, AItem, mRun.LineText);
  RunCommand(AItem);
  ActiveChanged;
end;

function TDpccEditorCompletionCommit.LostBlanks(const AItem: TDpccCompletionItem; ALine: Integer): string;
begin
  Result := FOpen.Lost;
  if (Result <> '') and AItem.HasTextEdit and ((AItem.TextEdit.StartLine <> ALine - 1) or
    (AItem.TextEdit.StartCharacter < FOpen.WordStart)) then
  begin
    Result := '';
  end;
end;

procedure TDpccEditorCompletionCommit.WatchAutoParen(const AView: IOTAEditView);
var
  mLineText: string;
begin
  mLineText := TDpccEditorBuffer.LineText(AView, AView.CursorPos.Line);
  FAutoParen := TDpccAutoParen.Start(AView.CursorPos.Line, TLspSession.ColumnToIndex(mLineText,
    AView.CursorPos.Col, TDpccEditorBuffer.TabStops(AView.Buffer)), mLineText);
  if Assigned(FOnOpenSignature) then
  begin
    TDpccMainThread.ForceQueue(TDpccFeature.Signature,
      procedure
      begin
        if Assigned(FOnOpenSignature) then
        begin
          FOnOpenSignature();
        end;
      end);
  end;
end;

procedure TDpccEditorCompletionCommit.WatchGuard(const AView: IOTAEditView; const AItem: TDpccCompletionItem;
  const ALineText: string);
var
  mView: IOTAEditView;
begin
  // Kam das ";" als Commit-Zeichen (#429), steht es schon da; dann gleich fragen.
  FGuard.Line := 0;
  if AItem.Kind <> TDpccItemKind.Constructor_ then
  begin
    Exit;
  end;
  FGuard.Line := AView.CursorPos.Line;
  FGuard.FileName := AView.Buffer.FileName;
  if (FCommitChar.WordEnd >= 0) and (FCommitChar.WordEnd < Length(ALineText)) and
    (ALineText[FCommitChar.WordEnd + 1] = ';') then
  begin
    mView := AView;
    TDpccMainThread.ForceQueue(TDpccFeature.Completion,
      procedure
      begin
        if GuardPending(mView) then
        begin
          Invoke(mView, True);
        end;
      end);
  end;
end;

procedure TDpccEditorCompletionCommit.RunCommand(const AItem: TDpccCompletionItem);
var
  mRunner: IDpccCompletionCommandRunner;
  mLog: TDpccLogProc;
begin
  if (AItem.Command = '') or not Assigned(FSession) then
  begin
    Exit;
  end;
  // Im Hintergrund über die Serverquelle: Der Stopp-Thread der Sitzung wartet auf den Befehl (WaitWorkersIdle),
  // bevor er die Sitzung freigibt.
  // Die Antwort wird nur protokolliert; die Änderungen des Servers kommen über workspace/applyEdit.
  mLog := FLog;
  if not Supports(FSources.Server, IDpccCompletionCommandRunner, mRunner) or
    not mRunner.RunCommand(AItem.Command, AItem.CommandArguments, cCommandTimeoutMs,
    procedure(const AAnswerJson, AError: string)
    begin
      if not Assigned(mLog) then
      begin
        Exit;
      end;
      if AError <> '' then
      begin
        mLog('Befehl des Eintrags fehlgeschlagen: ' + AError);
      end
      else if AAnswerJson = '' then
      begin
        mLog('Befehl des Eintrags ohne Antwort');
      end;
    end) then
  begin
    Log('Befehl des Eintrags nicht ausgeführt: keine Sitzung');
  end;
end;

procedure TDpccEditorCompletionCommit.CommitPlaceholders(const AView: IOTAEditView;
  const AItem: TDpccCompletionItem; const AText, ALineText: string; ALine, AEnd: Integer);
var
  mRun: TPlaceholderRun;
  mExpansion: TDpccPlaceholderExpansion;
  mEdits: TList<TPendingEdit>;
  mWordStart: Integer;
  mLost, mLineText: string;
begin
  mRun := Default(TPlaceholderRun);
  mRun.Item := AItem;
  mRun.Text := AText;
  // Leerraum, den der Editor am Zeilenende vor dem Wort entfernt hat: wieder vor den Text; die Einrückung zählt mit
  // ihm (er kann die ganze Einrückung der Zeile gewesen sein).
  mLost := LostBlanks(AItem, ALine);
  mLineText := ALineText;
  if mLost <> '' then
  begin
    Insert(mLost, mLineText, FOpen.WordStart + 1);
  end;
  // Zeilenumbrüche wie im Puffer, Einrückung wie die aktuelle Zeile.
  mRun.LineBreak := TTextLines.LineBreakOf(AText);
  mExpansion := TDpccPlaceholderText.Expand(mLost + AItem.PlaceholderText, TTextLines.IndentOf(mLineText),
    mRun.LineBreak);
  // Eintrag des Servers (#51): ab dem Anfang seines Bereichs; sonst das getippte Wort.
  mWordStart := FOpen.WordStart;
  if AItem.HasTextEdit and (AItem.TextEdit.StartLine = ALine - 1) then
  begin
    mWordStart := AItem.TextEdit.StartCharacter;
  end;
  mRun.StartChar := TDpccEditorBuffer.CharOffset(AText, ALine - 1, mWordStart);
  mEdits := TList<TPendingEdit>.Create;
  try
    mRun.AddEdits(mEdits, mRun.MainEdit(mExpansion, ALine, mWordStart, AEnd));
    mRun.Write(AView, mEdits);
  finally
    mEdits.Free;
  end;
  FPlaceholders.Start(AView, AText, TDpccEditorBuffer.Text(AView.Buffer), mRun.StartChar + mRun.CharShift,
    mExpansion, mRun.Fields);
  RunCommand(AItem);
  Log(Format('Eintrag mit Platzhaltern eingesetzt: %d Platzhalter, %d weitere Änderungen',
    [Integer(Length(mExpansion.Stops)), Integer(Length(AItem.AdditionalEdits))]));
end;

procedure TDpccEditorCompletionCommit.InsertTemplate(const AView: IOTAEditView; const AItem: TDpccCompletionItem);
var
  mView: IOTAEditView;
  mItem: TDpccCompletionItem;
begin
  mView := AView;
  mItem := AItem;
  // Nicht im Tastatur-Hook bzw. im Ereignis des Übernehmens: Die IDE startet beim Einsetzen ihre Vorlagen-Sitzung
  // (Sync Edit, Skripte) und öffnet womöglich selbst eine Liste.
  TDpccMainThread.ForceQueue(TDpccFeature.Completion,
    procedure
    var
      mTemplate: TDpccCodeTemplate;
      mText, mLineText: string;
      mCursor: TOTAEditPos;
      mCharacter: Integer;
    begin
      if (FTemplates = nil) or (mView = nil) or (mView.Buffer = nil) then
      begin
        Exit;
      end;
      if FTemplates.Insert(mView, mItem) then
      begin
        Exit;
      end;
      // Rückfall: Code der Vorlage mit den Platzhaltern von dpcc; Skripte der Vorlage entfallen.
      if not FTemplates.Store.Find(mItem.CodeTemplate, mItem.TemplateFile, mTemplate) then
      begin
        Exit;
      end;
      mItem.PlaceholderText := TDpccCodeTemplates.ToPlaceholders(mTemplate);
      if mItem.PlaceholderText = '' then
      begin
        Exit;
      end;
      mText := TDpccEditorBuffer.Text(mView.Buffer);
      mCursor := mView.CursorPos;
      mLineText := TDpccEditorBuffer.LineText(mView, mCursor.Line);
      mCharacter := TLspSession.ColumnToIndex(mLineText, mCursor.Col, TDpccEditorBuffer.TabStops(mView.Buffer));
      FOpen.WordStart := mCharacter;
      CommitPlaceholders(mView, mItem, mText, mLineText, mCursor.Line, mCharacter);
      Log('Vorlage mit den Platzhaltern von dpcc eingesetzt: ' + mItem.CodeTemplate);
    end);
end;

procedure TDpccEditorCompletionCommit.SkipAutoParen(const AView: IOTAEditView; ARemoveAt: Integer);
var
  mView: IOTAEditView;
  mLine: Integer;
begin
  mView := AView;
  mLine := FAutoParen.Line;
  if mLine = 0 then
  begin
    mLine := mView.CursorPos.Line;
  end;
  // Nicht im Benachrichtigungsaufruf selbst ändern, sondern gleich danach.
  TDpccMainThread.ForceQueue(TDpccFeature.Completion,
    procedure
    var
      mText: string;
      mOffset: Integer;
      mWriter: IOTAEditWriter;
      mCursor: TOTAEditPos;
    begin
      mText := TDpccEditorBuffer.Text(mView.Buffer);
      mOffset := TDpccEditorBuffer.ByteOffset(mText, mLine - 1, ARemoveAt);
      mCursor := mView.CursorPos;
      mWriter := mView.Buffer.CreateUndoableWriter;
      mWriter.CopyTo(mOffset);
      mWriter.DeleteTo(mOffset + 1);
      mWriter := nil;
      mView.CursorPos := mCursor;
      mView.Paint;
    end);
end;

procedure TDpccEditorCompletionCommit.RequestArguments(const AView: IOTAEditView; const AItem: TDpccCompletionItem;
  const ABefore: string);
var
  mArguments: IDpccCompletionArguments;
  mSession: TLspSession;
  mSpot: TDpccArgumentSpot;
  mLineText, mFileName, mBefore: string;
  mView: IOTAEditView;
  mOwner: TDpccEditorCompletionCommit;
  mAlive: TDpccAliveToken;
  mAliveRef: IInterface;
begin
  try
    mLineText := TDpccEditorBuffer.LineText(AView, AView.CursorPos.Line);
    if not TDpccArgumentSpot.At(AView.CursorPos.Line, mLineText, TLspSession.ColumnToIndex(mLineText,
      AView.CursorPos.Col, TDpccEditorBuffer.TabStops(AView.Buffer)), mSpot) then
    begin
      Log('Argumente vorbelegen: Cursor steht nicht zwischen den Klammern');
      Exit;
    end;
    if not Supports(FSources.Server, IDpccCompletionArguments, mArguments) then
    begin
      Exit;
    end;
    mFileName := AView.Buffer.FileName;
    // Sichtbare Bezeichner an der Stelle zwischen den Klammern im Stand nach dem Übernehmen: Den kennt der Server
    // noch nicht (die Liste kam vom Stand davor, Zusatzänderungen wie uses können Zeilen davor verschieben). Abgleich
    // wie beim Parameter-Hint im Hauptthread; Sync wartet nicht auf den Server, die Anfrage geht danach hinaus.
    mSession := nil;
    if Assigned(FSession) then
    begin
      mSession := FSession();
    end;
    if mSession <> nil then
    begin
      mSession.Sync(mFileName, TDpccEditorBuffer.Text(AView.Buffer));
    end;
    // Das "(" hinter dem Namen fragt hier nicht nach „Methode anlegen“ (#472): Der Name kommt aus der Liste, und
    // eine Liste an dieser Stelle verhinderte das Einsetzen.
    FCall.FileName := mFileName;
    FCall.Line := mSpot.Line;
    FCall.Character := mSpot.Inside;
    if FArgumentsAlive = nil then
    begin
      FArgumentsAlive := TDpccAliveToken.Create;
      FArgumentsAlive.Alive := True;
      FArgumentsAliveRef := FArgumentsAlive;
    end;
    mView := AView;
    mBefore := ABefore;
    mOwner := Self;
    mAlive := FArgumentsAlive;
    mAliveRef := FArgumentsAliveRef;
    // Ohne Anfrage (keine Sitzung, Eintrag ohne Fundort) kommt der Rückruf sofort mit ''.
    mArguments.CallArguments(AItem, mFileName, mSpot.Line - 1, mSpot.Inside,
      procedure(const ASnippet: string; const ADeclarable: TArray<Integer>)
      begin
        if not mAlive.Alive or (mAliveRef = nil) then
        begin
          Exit;
        end;
        try
          mOwner.ArgumentsArrived(mView, mBefore, mSpot, ASnippet, ADeclarable);
        except
          on E: Exception do
          begin
            TDpccGuard.Report(TDpccFeature.Completion, E);
          end;
        end;
      end);
  except
    on E: Exception do
    begin
      Log('Argumente vorbelegen: ' + E.Message);
      // Server weg ist erwartbar; anderes zählt die Sicherung.
      if not (E is ELspClientError) then
      begin
        TDpccGuard.Report(TDpccFeature.Completion, E);
      end;
    end;
  end;
end;

procedure TDpccEditorCompletionCommit.ArgumentsArrived(const AView: IOTAEditView; const ABefore: string;
  const ASpot: TDpccArgumentSpot; const ASnippet: string; const ADeclarable: TArray<Integer>);
var
  mEditors: IOTAEditorServices;
  mSameView: Boolean;
  mLine, mCharacter, mStop, mCount: Integer;
  mLineText, mText: string;
  mVerdict: TDpccArgumentsVerdict;
  mExpansion: TDpccPlaceholderExpansion;
  mPlace: TDpccPlaceholderStop;
  mWriter: IOTAEditWriter;
begin
  // Dieselbe Ansicht vorn; ohne sie zählt der Rest nicht.
  mSameView := (AView <> nil) and (AView.Buffer <> nil) and Supports(BorlandIDEServices, IOTAEditorServices,
    mEditors) and (mEditors.TopView = AView);
  mLine := 0;
  mLineText := '';
  mCharacter := -1;
  if mSameView then
  begin
    mLine := AView.CursorPos.Line;
    mLineText := TDpccEditorBuffer.LineText(AView, mLine);
    mCharacter := TLspSession.ColumnToIndex(mLineText, AView.CursorPos.Col, TDpccEditorBuffer.TabStops(AView.Buffer));
  end;
  // Liste offen, wird gerade geholt oder ist zum Öffnen vorgemerkt.
  mVerdict := ASpot.Check(ASnippet, mSameView, mLine, mLineText, mCharacter, PlaceholdersActive,
    FController.Active or FDelay.Timer.Enabled);
  if mVerdict <> TDpccArgumentsVerdict.Insert then
  begin
    Log('Argumente vorbelegen verworfen: ' + TDpccArgumentSpot.Name(mVerdict));
    Exit;
  end;
  // Die Verfolgung der automatischen ")" (#430) endet: Im Platzhalter-Modus darf eine getippte ")" sie nicht
  // entfernen.
  FAutoParen.Stop;
  mText := TDpccEditorBuffer.Text(AView.Buffer);
  mExpansion := TDpccPlaceholderText.Expand(TDpccArgumentSpot.Body(ASnippet), '', TTextLines.LineBreakOf(mText));
  // Die automatische ")" durch Platzhalter, ")" und Endposition ersetzen; ein Schreiber = ein Undo-Schritt.
  mStop := TDpccEditorBuffer.ByteOffset(mText, ASpot.Line - 1, ASpot.Inside);
  mWriter := AView.Buffer.CreateUndoableWriter;
  mWriter.CopyTo(mStop);
  mWriter.DeleteTo(mStop + 1);
  mWriter.Insert(PAnsiChar(UTF8Encode(mExpansion.Text)));
  mWriter := nil;
  // Platzhalter, deren Parametername sich als lokale Variable anlegen ließe: Dort öffnet PlaceholderSelected die
  // Liste mit dem Eintrag „var Name: Typ anlegen“. Angelegt wird erst, wenn der Nutzer ihn übernimmt.
  FDeclarable := ADeclarable;
  if FPlaceholders <> nil then
  begin
    FPlaceholders.OnSelected := PlaceholderSelected;
  end;
  // Platzhalter-Modus wie bei Einträgen mit Platzhaltern, erster Platzhalter markiert. ABefore ist der Stand vor dem
  // Übernehmen; der Modus nutzt ihn nicht mehr, sein Ende fasst die Undo-Schritte nicht zusammen.
  // Art Arguments (Schritt 4b): Tippen im Platzhalter öffnet die Liste, Esc im Hint beendet den Modus mit.
  StartPlaceholders(AView, ABefore, TDpccEditorBuffer.CharOffset(mText, ASpot.Line - 1, ASpot.Inside), mExpansion,
    TDpccPlaceholderKind.Arguments);
  // Schritt 4b: Die Anfrage des Hints aus WatchAutoParen kam in der IDE-Prüfung nach dem Einsetzen nie an: Schließt
  // der Hint, solange die Antwort aussteht (Close in Recheck oder beim Wechsel der Ansicht), bricht er sie still ab.
  // Jetzt, mit markiertem erstem Platzhalter, neu anfordern; ist er für diesen Aufruf noch offen, zieht Invoke nur
  // den Parameter nach.
  if PlaceholdersActive then
  begin
    ReopenSignature;
  end;
  mCount := 0;
  for mPlace in mExpansion.Stops do
  begin
    if mPlace.Number > 0 then
    begin
      Inc(mCount);
    end;
  end;
  Log(Format('Argumente vorbelegt: %d Platzhalter, %d mit anlegbarem Namen', [mCount,
    Integer(Length(ADeclarable))]));
end;

procedure TDpccEditorCompletionCommit.PlaceholderSelected(ANumber: Integer);
var
  mIndex, mFound: Integer;
  mOwner: TDpccEditorCompletionCommit;
  mAlive: TDpccAliveToken;
  mAliveRef: IInterface;
begin
  mFound := -1;
  for mIndex := 0 to High(FDeclarable) do
  begin
    if FDeclarable[mIndex] = ANumber then
    begin
      mFound := mIndex;
    end;
  end;
  if (mFound < 0) or (FArgumentsAlive = nil) then
  begin
    Exit;
  end;
  // Je Platzhalter einmal: Wer zurückspringt, bekommt die Liste nicht noch einmal aufgedrängt.
  Delete(FDeclarable, mFound, 1);
  mOwner := Self;
  mAlive := FArgumentsAlive;
  mAliveRef := FArgumentsAliveRef;
  // Gleich danach: Der Aufruf kommt aus dem Markieren (Start bzw. Tab im Tastatur-Hook).
  TDpccMainThread.ForceQueue(TDpccFeature.Completion,
    procedure
    var
      mEditors: IOTAEditorServices;
    begin
      if not mAlive.Alive or (mAliveRef = nil) or not mOwner.PlaceholdersActive or
        not Supports(BorlandIDEServices, IOTAEditorServices, mEditors) or (mEditors.TopView = nil) then
      begin
        Exit;
      end;
      // Wie Strg+Leertaste an der Schreibmarke hinter dem markierten Namen; Schalter DeclareLocal aus: Der Eintrag
      // fällt aus der Antwort (TDpccServerCompletionProvider.DeclareLocalAllowed), es bleibt die übliche Liste.
      mOwner.Invoke(mEditors.TopView);
    end);
end;

function TDpccEditorCompletionCommit.OutsideEdits(const AItem: TDpccCompletionItem;
  const AText: string): TDpccPlaceholderEdits;
var
  mTextEdit: TDpccTextEdit;
  mEdit: TDpccPlaceholderEdit;
  mIndex, mInner: Integer;
begin
  Result := nil;
  // Wie TCommitRun.AddEdits.
  if not (TDpccIdeSettings.Current.AutoUses or AItem.IsAction) then
  begin
    Exit;
  end;
  for mTextEdit in AItem.AdditionalEdits do
  begin
    mEdit.Start := TDpccEditorBuffer.CharOffset(AText, mTextEdit.StartLine, mTextEdit.StartCharacter);
    mEdit.Stop := TDpccEditorBuffer.CharOffset(AText, mTextEdit.EndLine, mTextEdit.EndCharacter);
    mEdit.Text := mTextEdit.NewText;
    // "$0" im neuen Text (#472) steht nicht im Puffer.
    mEdit.Text := StringReplace(mEdit.Text, cCaretMarker, '', []);
    Result := Result + [mEdit];
  end;
  for mIndex := 1 to High(Result) do
  begin
    for mInner := mIndex downto 1 do
    begin
      if Result[mInner].Start < Result[mInner - 1].Start then
      begin
        mEdit := Result[mInner];
        Result[mInner] := Result[mInner - 1];
        Result[mInner - 1] := mEdit;
      end;
    end;
  end;
end;

procedure TDpccEditorCompletionCommit.StartPlaceholders(const AView: IOTAEditView; const ABefore: string;
  AOffset: Integer; const AExpansion: TDpccPlaceholderExpansion; AKind: TDpccPlaceholderKind);
begin
  if (AView = nil) or (AView.Buffer = nil) or (FPlaceholders = nil) then
  begin
    Exit;
  end;
  Close;
  FPlaceholders.Start(AView, ABefore, TDpccEditorBuffer.Text(AView.Buffer), AOffset, AExpansion, nil, AKind);
end;

procedure TDpccEditorCompletionCommit.ReopenSignature;
var
  mOpen: TProc;
  mAlive: TDpccAliveToken;
  mAliveRef: IInterface;
begin
  if not Assigned(FOnOpenSignature) or (FArgumentsAlive = nil) then
  begin
    Exit;
  end;
  mOpen := FOnOpenSignature;
  mAlive := FArgumentsAlive;
  mAliveRef := FArgumentsAliveRef;
  // Gleich danach, wenn der erste Platzhalter markiert ist; wie WatchAutoParen über den Haken des Managers. Ist der
  // Hint für diesen Aufruf schon offen, zieht Invoke nur den Parameter nach, sonst fragt es neu.
  TDpccMainThread.ForceQueue(TDpccFeature.Signature,
    procedure
    begin
      if mAlive.Alive and (mAliveRef <> nil) then
      begin
        mOpen();
      end;
    end);
end;

end.
