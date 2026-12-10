unit dpcc.UI.Completion.DocTip;

// Doku zum gewählten Eintrag neben der Vervollständigungsliste (P1): schmales Fenster ohne Fokus, das nur zeichnet,
// was TDpccCompletionDoc (dpcc.Core.Completion.Docs) liefert, in dieser Reihenfolge:
//   Deklaration   in der Editorschrift auf UI-Größe, auf der Fläche der Kopfzeile wie im Tooltip (Look.HeadBack,
//                 Farben aus Look.Marked), höchstens cDeclarationLines Zeilen
//   Hinweis       deprecated usw. in Look.Warn, bei WarnBackUsed auf Look.WarnBack, höchstens cWarnLines Zeilen
//   Zusammenfassung  in der UI-Schrift, höchstens cSummaryLines Zeilen, Rest mit „…“
//   Überladungen  „n Überladungen“ gedämpft, darunter je Überladung eine Zeile Code, gekürzt mit „…“
// Zwischen den Teilen eine dünne Trennlinie; Rand Look.HoverFrame, Intensiv mit dem Balken oben wie der Tooltip.
// Breite höchstens cMaxWidth (logische Pixel), Höhe folgt dem Inhalt; kein Scrollen. Neuer Inhalt ersetzt den alten
// im stehenden Fenster (doppelt gepuffert, kein Verbergen dazwischen). Lage: TDpccDocPlacement neben der Liste.
// Barrierefreiheit (#447): Rolle Tooltip; der Inhalt wird angesagt.

interface

uses
  System.Classes,
  System.Types,
  Vcl.Graphics,
  dpcc.Core.Completion.Docs,
  dpcc.Core.Style.Color,
  dpcc.UI.Popup.Window;

type
  TDpccCompletionDocTip = class(TDpccPopupWindow)
  public const
    /// <summary>Breiten in logischen Pixeln (96 dpi).</summary>
    cMaxWidth = 420;
    cMinWidth = 200;
    /// <summary>Abstand zur Liste.</summary>
    cGap = 2;
    cDeclarationLines = 3;
    cWarnLines = 2;
    cSummaryLines = 6;
  private type
    TLineRole = (lrDeclaration, lrWarn, lrSummary, lrOverloadHead, lrOverload, lrSeparator);
    TLine = record
      Role: TLineRole;
      Text: string;
    end;
  private const
    cPadX = 8;
    cPadY = 5;
    cSeparatorSpace = 7;
  private
    FDoc: TDpccCompletionDoc;
    FLines: TArray<TLine>;
    FCodeFont: TFont;
    /// <summary>Schrift, mit der Measure misst; breiteste Zeile des letzten Layouts.</summary>
    FMeasureRole: TLineRole;
    FWidest: Integer;
    function Measure(const AText: string): Integer;
    procedure PrepareFonts;
    function FontOf(ARole: TLineRole): TFont;
    function LineHeight(ARole: TLineRole): Integer;
    /// <summary>Zeilen für die Innenbreite AInner.</summary>
    procedure Layout(AInner: Integer);
    function ContentHeight: Integer;
    function SpokenText: string;
  protected
    procedure Paint; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    function FrameColor: TDpccColor; override;
    /// <summary>Zeigt ADoc neben AList (Bildschirmkoordinaten) im Arbeitsbereich des Monitors der Liste; leerer
    /// Inhalt oder kein Platz verbirgt das Fenster. False, wenn nichts gezeigt wird.</summary>
    function ShowDoc(const ADoc: TDpccCompletionDoc; const AList: TRect): Boolean;
    /// <summary>Wie ShowDoc mit vorgegebenem Arbeitsbereich (Tests).</summary>
    function ShowDocIn(const ADoc: TDpccCompletionDoc; const AList, AWork: TRect): Boolean;
    /// <summary>Lage zur Liste neu, Inhalt bleibt (Liste verschoben oder breiter).</summary>
    procedure FollowList(const AList: TRect);
    property Doc: TDpccCompletionDoc read FDoc;
  end;

implementation

uses
  Winapi.Windows,
  System.SysUtils,
  System.Math,
  dpcc.Core.Style.Look,
  dpcc.UI.Popup.Accessibility,
  dpcc.UI.Completion.Strings;

{ TDpccCompletionDocTip }

constructor TDpccCompletionDocTip.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FCodeFont := TFont.Create;
  DoubleBuffered := True;
  SetAccessible(cUiaToolTipControlType, TDpccCompletionStrings.Text(TDpccCompletionTextId.AccessDocs));
end;

destructor TDpccCompletionDocTip.Destroy;
begin
  FCodeFont.Free;
  inherited;
end;

function TDpccCompletionDocTip.FrameColor: TDpccColor;
begin
  Result := Look.HoverFrame;
end;

procedure TDpccCompletionDocTip.PrepareFonts;
begin
  // Code in der Editorschrift, aber so groß wie die UI-Schrift (wie im Tooltip).
  FCodeFont.Assign(Font);
  FCodeFont.Height := UIFont.Height;
  FCodeFont.Style := [];
end;

function TDpccCompletionDocTip.FontOf(ARole: TLineRole): TFont;
begin
  case ARole of
    lrDeclaration, lrOverload:
      Result := FCodeFont;
  else
    Result := UIFont;
  end;
end;

function TDpccCompletionDocTip.LineHeight(ARole: TLineRole): Integer;
begin
  if ARole = lrSeparator then
  begin
    Exit(Scale(cSeparatorSpace));
  end;
  Canvas.Font := FontOf(ARole);
  Result := Canvas.TextHeight('Ag') + Scale(2);
end;

function TDpccCompletionDocTip.Measure(const AText: string): Integer;
begin
  Canvas.Font := FontOf(FMeasureRole);
  Result := Canvas.TextWidth(AText);
end;

procedure TDpccCompletionDocTip.Layout(AInner: Integer);
var
  mMeasure: TDpccTextMeasure;

  procedure Add(ARole: TLineRole; const AText: string);
  var
    mLine: TLine;
  begin
    mLine.Role := ARole;
    mLine.Text := AText;
    FLines := FLines + [mLine];
    if AText <> '' then
    begin
      FMeasureRole := ARole;
      FWidest := Max(FWidest, Measure(AText));
    end;
  end;

  procedure AddWrapped(ARole: TLineRole; const AText: string; AMaxLines: Integer);
  var
    mText: string;
  begin
    FMeasureRole := ARole;
    for mText in TDpccDocWrap.Lines(AText, AInner, AMaxLines, mMeasure) do
    begin
      Add(ARole, mText);
    end;
  end;

  procedure AddSeparator;
  begin
    if FLines <> nil then
    begin
      Add(lrSeparator, '');
    end;
  end;

var
  mOverload: string;
  mMore: Integer;
begin
  FLines := nil;
  FWidest := 0;
  mMeasure := Measure;
  if FDoc.Declaration <> '' then
  begin
    AddWrapped(lrDeclaration, FDoc.Declaration, cDeclarationLines);
  end;
  if FDoc.Deprecation <> '' then
  begin
    AddSeparator;
    AddWrapped(lrWarn, FDoc.Deprecation, cWarnLines);
  end;
  if FDoc.Summary <> '' then
  begin
    AddSeparator;
    AddWrapped(lrSummary, FDoc.Summary, cSummaryLines);
  end;
  if FDoc.OverloadCount > 1 then
  begin
    AddSeparator;
    Add(lrOverloadHead, TDpccCompletionStrings.Fmt(TDpccCompletionTextId.DocOverloads,
      [FDoc.OverloadCount]));
    for mOverload in FDoc.Overloads do
    begin
      FMeasureRole := lrOverload;
      Add(lrOverload, TDpccDocWrap.Fit(mOverload, AInner, mMeasure));
    end;
    mMore := FDoc.OverloadCount - 1 - Length(FDoc.Overloads);
    if mMore > 0 then
    begin
      Add(lrOverloadHead, TDpccCompletionStrings.Fmt(TDpccCompletionTextId.DocMoreOverloads, [mMore]));
    end;
  end;
end;

function TDpccCompletionDocTip.ContentHeight: Integer;
var
  mLine: TLine;
begin
  Result := 2 * Scale(cPadY);
  for mLine in FLines do
  begin
    Inc(Result, LineHeight(mLine.Role));
  end;
end;

function TDpccCompletionDocTip.SpokenText: string;
var
  mLine: TLine;
begin
  Result := '';
  for mLine in FLines do
  begin
    if mLine.Text <> '' then
    begin
      Result := Result + mLine.Text + ' ';
    end;
  end;
  Result := Trim(Result);
end;

function TDpccCompletionDocTip.ShowDoc(const ADoc: TDpccCompletionDoc; const AList: TRect): Boolean;
begin
  Result := ShowDocIn(ADoc, AList, WorkAreaAt(AList.CenterPoint));
end;

function TDpccCompletionDocTip.ShowDocIn(const ADoc: TDpccCompletionDoc; const AList, AWork: TRect): Boolean;
var
  mRect: TRect;
  mWidth: Integer;
begin
  FDoc := ADoc;
  Result := False;
  if ADoc.IsEmpty then
  begin
    FLines := nil;
    HidePopup;
    Exit;
  end;
  PrepareFonts;
  // Erst die Breite (rechts, links oder schmaler), dann die Zeilen für diese Breite, dann die Höhe.
  if not TDpccDocPlacement.Place(AList, AWork, Scale(cMaxWidth), 1, Scale(cMinWidth), Scale(cGap), mRect) then
  begin
    FLines := nil;
    HidePopup;
    Exit;
  end;
  mWidth := mRect.Width;
  Layout(mWidth - 2 * Scale(cPadX));
  if FLines = nil then
  begin
    HidePopup;
    Exit;
  end;
  // Schmaler als die Höchstbreite, wenn alle Zeilen kürzer sind.
  mWidth := Min(mWidth, Max(Scale(cMinWidth), FWidest + 2 * Scale(cPadX) + 2));
  TDpccDocPlacement.Place(AList, AWork, mWidth, ContentHeight, Scale(cMinWidth), Scale(cGap), mRect);
  ShowAt(mRect);
  Invalidate;
  Announce(SpokenText);
  Result := True;
end;

procedure TDpccCompletionDocTip.FollowList(const AList: TRect);
var
  mRect: TRect;
begin
  if not IsShown or (FLines = nil) then
  begin
    Exit;
  end;
  if TDpccDocPlacement.Place(AList, WorkAreaAt(AList.CenterPoint), Width, Height, Width, Scale(cGap), mRect) then
  begin
    if mRect <> BoundsRect then
    begin
      ShowAt(mRect);
    end;
  end
  else
  begin
    // Neben der verschobenen Liste ist kein Platz mehr für dieselbe Breite: neu setzen.
    ShowDoc(FDoc, AList);
  end;
end;

procedure TDpccCompletionDocTip.Paint;
var
  mLine: TLine;
  mY, mHeight, mLeft, mRight, mIndex, mHeadEnd: Integer;
  mMarked: TDpccLook;
begin
  Canvas.Brush.Style := bsSolid;
  Canvas.Brush.Color := ToColor(Colors.Surface);
  Canvas.FillRect(ClientRect);
  mLeft := Scale(cPadX);
  mRight := ClientWidth - Scale(cPadX);
  mMarked := Look.Marked;
  // Kopfzeile: Fläche hinter den Zeilen der Deklaration, von Innenrand zu Innenrand, ab dem oberen Rand.
  mHeadEnd := Scale(cPadY);
  for mLine in FLines do
  begin
    if mLine.Role <> lrDeclaration then
    begin
      Break;
    end;
    Inc(mHeadEnd, LineHeight(mLine.Role));
  end;
  if mHeadEnd > Scale(cPadY) then
  begin
    FillBox(Rect(1, 1, ClientWidth - 1, mHeadEnd + Scale(cPadY) div 2), Look.HeadBack);
  end;
  mY := Scale(cPadY);
  for mIndex := 0 to High(FLines) do
  begin
    mLine := FLines[mIndex];
    mHeight := LineHeight(mLine.Role);
    case mLine.Role of
      lrSeparator:
        begin
          // Die Fläche der Kopfzeile reicht bis an die Trennlinie; ohne Kopfzeile eine dünne Linie.
          if not ((mIndex > 0) and (FLines[mIndex - 1].Role = lrDeclaration)) then
          begin
            FillBox(Rect(mLeft, mY + mHeight div 2, mRight, mY + mHeight div 2 + 1), Colors.Line);
          end;
        end;
      lrWarn:
        begin
          if Look.WarnBackUsed then
          begin
            FillBox(Rect(1, mY, ClientWidth - 1, mY + mHeight), Look.WarnBack);
          end;
          Canvas.Font := FontOf(mLine.Role);
          Canvas.Font.Color := ToColor(Look.Warn);
          Canvas.Brush.Style := bsClear;
          Canvas.TextOut(mLeft, mY + 1, mLine.Text);
        end;
    else
      Canvas.Font := FontOf(mLine.Role);
      case mLine.Role of
        lrDeclaration:
          Canvas.Font.Color := ToColor(mMarked.Colors.Text);
        lrOverloadHead:
          Canvas.Font.Color := ToColor(Colors.Muted);
      else
        Canvas.Font.Color := ToColor(Colors.Text);
      end;
      Canvas.Brush.Style := bsClear;
      Canvas.TextOut(mLeft, mY + 1, mLine.Text);
    end;
    Inc(mY, mHeight);
  end;
  Canvas.Brush.Style := bsSolid;
  if Look.MarkBarUsed then
  begin
    FillBox(Rect(1, 1, ClientWidth - 1, 1 + Scale(cDpccLookMarkBar)), Look.MarkBar);
  end;
  PaintBorder;
end;

end.
