unit Shell.LspServer.RadStudio.Dialect.Hover;

// Teil von Shell.LspServer.RadStudio.Dialect: Hover und Parameterhilfe im Format der RAD-Studio-IDE – Gerüst wie
// DelphiLSP (HoverHtml), Kopfzeile aus dem dpcc-Teil der Antwort des Servers (HoverCaption), die Blöcke Summary,
// Parameters, Returns und Remarks und die doppelt maskierte documentation der Parameterhilfe; dazu die Texttabelle
// für „optional, Standard …“. Eigenständig, weil es nur Antworten des Servers in HTML umformt, ohne Zustand des
// Übersetzers. Die gleichnamigen Klassenmethoden von TRadStudioDialect rufen diese Routinen.

interface

uses
  System.JSON;

type
  /// <summary>Hover und Parameterhilfe für die IDE.</summary>
  TRadHover = class
  public
    /// <summary>Hover im Format der IDE (HTML aus dem dpcc-Teil) aus der Antwort des Servers; der Aufrufer übernimmt
    /// es.</summary>
    class function HoverAnswer(AResult: TJSONValue): TJSONValue; static;
    /// <summary>Parameterhilfe im Format der IDE; der Aufrufer übernimmt sie.</summary>
    class function SignatureAnswer(AResult: TJSONValue): TJSONValue; static;
    /// <summary>Gerüst des Hovers wie DelphiLSP (CRLF, Tabs vor dem Verweis); ohne AFileName bzw. mit ALine &lt; 0
    /// ohne Verweis. ALine 0-basiert, ABody fertiges HTML.</summary>
    class function HoverHtml(const ACaption, AFileName: string; ALine: Integer; const ABody: string): string; static;
    /// <summary>Kopfzeile des Hovers aus den Teilen des dpcc-Objekts (declaration, kind, container, unit, file,
    /// value).</summary>
    class function HoverCaption(const ADeclaration, AKind, AContainer, AUnitName, AFileName,
      AValue: string): string; static;
    class function HtmlEscape(const AText: string): string; static;
    /// <summary>AText als Inhalt eines JSON-Strings maskiert (\\, \", \r, \n, \t): für die doppelt maskierte
    /// documentation der Parameterhilfe.</summary>
    class function JsonEscaped(const AText: string): string; static;
    /// <summary>Markdown grob als Klartext (Backticks, Sternchen, Rauten am Zeilenanfang, Trennlinien).</summary>
    class function PlainOf(const AMarkdown: string): string; static;
  end;

implementation

uses
  System.Generics.Collections,
  System.SysUtils,
  System.StrUtils,
  dpcc.Common.Localization.Texts,
  Shell.LspServer.RadStudio.Dialect.Syntax;

const
  cCrLf = #13#10;
  cArrow = #$2192;
  cBlockBreak = #10#10;
  /// <summary>Trenner vor „optional, Standard …“ in der Doku eines Parameters, wie im Parameter-Hint des Plugins.
  /// </summary>
  cMiddleDot = ' ' + #$00B7 + ' ';

type
  /// <summary>Texte der Unit in beiden Sprachen (#1458).</summary>
  TRadDialectText = (OptionalDefault);

const
  /// <summary>Wie TDpccTextId.OptionalDefault im Plugin (dpcc.UI.Strings).</summary>
  cTexts: array[TRadDialectText] of TDpccText = (
    (De: 'optional, Standard %s'; En: 'optional, default %s'));

/// <summary>A und B mit &lt;br&gt; verbunden; leere Teile fallen weg.</summary>
function JoinText(const A, B: string): string;
begin
  if A = '' then
  begin
    Result := B;
  end
  else if B = '' then
  begin
    Result := A;
  end
  else
  begin
    Result := A + '<br>' + B;
  end;
end;

/// <summary>Block "&lt;h4&gt;Titel&lt;/h4&gt;…" wie DelphiLSP; '' ohne Text.</summary>
function TitledBlock(const ATitle, AText: string): string;
begin
  Result := '';
  if AText <> '' then
  begin
    Result := '<h4>' + ATitle + '</h4>' + cCrLf + '<P>' + cCrLf + '<DL>' + AText + '</DL>' + cCrLf + '</P>' + cCrLf;
  end;
end;

/// <summary>Teilstücke eines Doku-Abschnitts (dpcc.Common.Lsp.Documentation) als HTML.</summary>
function RunsHtml(ARuns: TJSONArray): string;
var
  mRun: TJSONValue;
  mKind, mText: string;
begin
  Result := '';
  if ARuns = nil then
  begin
    Exit;
  end;
  for mRun in ARuns do
  begin
    if not (mRun is TJSONObject) then
    begin
      Continue;
    end;
    mKind := TJSONObject(mRun).GetValue<string>('kind', '');
    mText := TJSONObject(mRun).GetValue<string>('text', '');
    if mText = '' then
    begin
      mText := TJSONObject(mRun).GetValue<string>('target', '');
    end;
    if (mKind = 'br') or (mKind = 'para') or (mKind = 'bullet') or (mKind = 'codeblock') then
    begin
      if Result <> '' then
      begin
        Result := Result + '<br>';
      end;
    end
    else if (mKind = 'cell') and (Result <> '') then
    begin
      Result := Result + ' ';
    end;
    Result := Result + TRadHover.HtmlEscape(mText);
  end;
  Result := Trim(Result);
end;

/// <summary>Text aus documentation (String oder MarkupContent); '' ohne.</summary>
function DocumentationText(AValue: TJSONValue): string;
begin
  Result := '';
  if AValue is TJSONObject then
  begin
    Result := TJSONObject(AValue).GetValue<string>('value', '');
    if SameText(TJSONObject(AValue).GetValue<string>('kind', ''), 'markdown') then
    begin
      Result := TRadHover.PlainOf(Result);
    end;
  end
  else if (AValue is TJSONString) and not (AValue is TJSONNumber) then
  begin
    Result := AValue.Value;
  end;
end;

/// <summary>contents des Servers (String, MarkupContent oder Liste) als Klartext.</summary>
function ContentsText(AContents: TJSONValue): string;
var
  mItem: TJSONValue;
begin
  Result := '';
  if AContents is TJSONArray then
  begin
    for mItem in TJSONArray(AContents) do
    begin
      if Result <> '' then
      begin
        Result := Result + #13#10;
      end;
      Result := Result + DocumentationText(mItem);
    end;
  end
  else
  begin
    Result := DocumentationText(AContents);
  end;
end;

/// <summary>Blöcke des Hovers aus dem dpcc-Objekt: Summary, Parameters (je Parameter aus AParameters mit Typ und
/// Doku), Returns, Remarks.</summary>
function DpccBody(ADpcc: TJSONObject; const AParameters: TArray<string>): string;
var
  mSections, mRuns: TJSONArray;
  mSection: TJSONValue;
  mSummary, mReturns, mRemarks, mKind, mText, mName, mType, mDoc, mParameter: string;
  mNames, mTexts: TArray<string>;
  mIndex: Integer;
begin
  mSummary := '';
  mReturns := '';
  mRemarks := '';
  mNames := nil;
  mTexts := nil;
  if ADpcc.TryGetValue<TJSONArray>('documentation.sections', mSections) then
  begin
    for mSection in mSections do
    begin
      if not (mSection is TJSONObject) then
      begin
        Continue;
      end;
      mKind := TJSONObject(mSection).GetValue<string>('kind', '');
      mRuns := nil;
      if TJSONObject(mSection).GetValue('runs') is TJSONArray then
      begin
        mRuns := TJSONArray(TJSONObject(mSection).GetValue('runs'));
      end;
      mText := RunsHtml(mRuns);
      if mKind = 'summary' then
      begin
        mSummary := JoinText(mSummary, mText);
      end
      else if mKind = 'param' then
      begin
        mNames := mNames + [TJSONObject(mSection).GetValue<string>('name', '')];
        mTexts := mTexts + [mText];
      end
      else if mKind = 'returns' then
      begin
        mReturns := JoinText(mReturns, mText);
      end
      else if mKind = 'remarks' then
      begin
        mRemarks := JoinText(mRemarks, mText);
      end;
    end;
  end
  else
  begin
    // Kommentar ohne XMLDoc: als Summary.
    mSummary := TRadHover.HtmlEscape(Trim(ADpcc.GetValue<string>('documentationText', '')));
  end;
  Result := '';
  if mSummary <> '' then
  begin
    Result := '<p>' + mSummary + '</p>' + cCrLf;
  end;
  if Length(AParameters) > 0 then
  begin
    // Wie DelphiLSP bei jeder Routine mit Parametern, auch ohne Doku.
    Result := Result + '<h4>Parameters</h4>' + cCrLf + '<P>' + cCrLf + '<DL>' + cCrLf;
    for mParameter in AParameters do
    begin
      TRadSyntax.SplitParameter(mParameter, mName, mType);
      mDoc := '';
      for mIndex := 0 to High(mNames) do
      begin
        if SameText(mNames[mIndex], mName) then
        begin
          mDoc := mTexts[mIndex];
          Break;
        end;
      end;
      Result := Result + '<DT><I>' + TRadHover.HtmlEscape(mName) + '</I></DT>' + cCrLf + '<DD>' +
        TRadHover.HtmlEscape(mType) + '</DD>' + cCrLf + '<DD>' + mDoc + '</DD>' + cCrLf;
    end;
    Result := Result + '</DL>' + cCrLf + '</P>' + cCrLf;
  end;
  Result := Result + TitledBlock('Returns', mReturns) + TitledBlock('Remarks', mRemarks);
end;

/// <summary>Hover-HTML aus dem dpcc-Objekt der Antwort des Servers.</summary>
function DpccHoverHtml(ADpcc: TJSONObject): string;
var
  mDeclaration, mKind, mFile, mCaption: string;
  mHead: TRadRoutineHead;
begin
  mDeclaration := ADpcc.GetValue<string>('declaration', '');
  mKind := ADpcc.GetValue<string>('kind', '');
  mFile := ADpcc.GetValue<string>('file', '');
  mCaption := TRadHover.HoverCaption(mDeclaration, mKind, ADpcc.GetValue<string>('container', ''),
    ADpcc.GetValue<string>('unit', ''), mFile, ADpcc.GetValue<string>('value', ''));
  mHead := Default(TRadRoutineHead);
  if (mKind = 'method') or (mKind = 'constructor') or (mKind = 'routine') then
  begin
    TRadSyntax.ParseRoutine(TRadSyntax.CollapseSpaces(mDeclaration), mHead);
  end;
  Result := TRadHover.HoverHtml(mCaption, mFile, ADpcc.GetValue<Integer>('line', -1),
    DpccBody(ADpcc, mHead.Parameters));
end;

/// <summary>Blöcke der Parameterhilfe aus dem Klartext des Servers (TXmlDoc.ToPlainText ohne Parameter): erster
/// Absatz Summary, Zeilen mit "→" Returns, der Rest Remarks.</summary>
function SignatureBody(const AText: string): string;
var
  mBlock, mText, mLine, mSummary, mReturns, mRemarks: string;
  mLines: TArray<string>;
begin
  mSummary := '';
  mReturns := '';
  mRemarks := '';
  for mBlock in StringReplace(Trim(AText), #13#10, #10, [rfReplaceAll]).Split([cBlockBreak]) do
  begin
    mText := Trim(mBlock);
    if mText = '' then
    begin
      Continue;
    end;
    mLines := mText.Split([#10]);
    if StartsStr(cArrow, mLines[0]) then
    begin
      for mLine in mLines do
      begin
        if StartsStr(cArrow, mLine) then
        begin
          mReturns := JoinText(mReturns, TRadHover.HtmlEscape(Trim(Copy(mLine, 2, MaxInt))));
        end
        else
        begin
          mRemarks := JoinText(mRemarks, TRadHover.HtmlEscape(Trim(mLine)));
        end;
      end;
    end
    else if mSummary = '' then
    begin
      mSummary := TRadHover.HtmlEscape(mText);
    end
    else
    begin
      mRemarks := JoinText(mRemarks, TRadHover.HtmlEscape(mText));
    end;
  end;
  Result := '';
  if mSummary <> '' then
  begin
    Result := '<p>' + mSummary + '</p>' + cCrLf;
  end;
  Result := Result + TitledBlock('Returns', mReturns) + TitledBlock('Remarks', mRemarks);
end;

/// <summary>Parameter einer Signatur des Servers: label als Text (Bereich im label der Signatur) und Doku.</summary>
procedure ServerParameters(ASignature: TJSONObject; const ALabel: string; out ALabels, ADocs: TArray<string>);
var
  mParameters: TJSONArray;
  mValue, mLabelValue: TJSONValue;
  mParameter: TJSONObject;
  mText: string;
  mStart, mEnd: Integer;
begin
  ALabels := nil;
  ADocs := nil;
  if not ASignature.TryGetValue<TJSONArray>('parameters', mParameters) then
  begin
    Exit;
  end;
  for mValue in mParameters do
  begin
    if not (mValue is TJSONObject) then
    begin
      Continue;
    end;
    mParameter := TJSONObject(mValue);
    mLabelValue := mParameter.GetValue('label');
    mText := '';
    if (mLabelValue is TJSONArray) and (TJSONArray(mLabelValue).Count = 2) then
    begin
      // Bereich [Anfang, Ende) im Label der Signatur.
      mStart := TJSONArray(mLabelValue).Items[0].GetValue<Integer>;
      mEnd := TJSONArray(mLabelValue).Items[1].GetValue<Integer>;
      mText := Copy(ALabel, mStart + 1, mEnd - mStart);
    end
    else if mLabelValue <> nil then
    begin
      mText := mLabelValue.Value;
    end;
    ALabels := ALabels + [mText];
    ADocs := ADocs + [DocumentationText(mParameter.GetValue('documentation'))];
  end;
end;

/// <summary>Klasse bzw. Unit vor dem Namen in der Kopfzeile der Parameterhilfe wie DelphiLSP ("TProbe.",
/// "System.SysUtils.", bei Methoden anderer Units beides wie im Hover); aus data.unit und data.container der
/// Signatur des Servers, '' ohne.</summary>
function SignatureQualifier(ASignature: TJSONObject): string;
var
  mData: TJSONObject;
  mUnit, mContainer: string;
begin
  Result := '';
  if not ASignature.TryGetValue<TJSONObject>('data', mData) then
  begin
    Exit;
  end;
  mUnit := mData.GetValue<string>('unit', '');
  mContainer := mData.GetValue<string>('container', '');
  if mUnit <> '' then
  begin
    Result := mUnit + '.';
  end;
  if mContainer <> '' then
  begin
    Result := Result + mContainer + '.';
  end;
end;

/// <summary>Doku eines Parameters für die IDE: ADoc, bei einem Standardwert in AParameter ("Index: Integer = 0")
/// dahinter „optional, Standard 0“ wie im Parameter-Hint des Plugins (ohne Doku allein).</summary>
function ParameterDoc(const AParameter, ADoc: string): string;
var
  mPos: Integer;
  mDefault: string;
begin
  Result := ADoc;
  mPos := Pos('=', AParameter);
  if mPos = 0 then
  begin
    Exit;
  end;
  mDefault := Trim(Copy(AParameter, mPos + 1, MaxInt));
  if mDefault = '' then
  begin
    Exit;
  end;
  mDefault := cTexts[TRadDialectText.OptionalDefault].Fmt([mDefault]);
  if Result = '' then
  begin
    Result := mDefault;
  end
  else
  begin
    Result := Result + cMiddleDot + mDefault;
  end;
end;

class function TRadHover.PlainOf(const AMarkdown: string): string;
var
  mLines: TArray<string>;
  mLine, mText: string;
  mBuilder: TStringBuilder;
begin
  mBuilder := TStringBuilder.Create;
  try
    mLines := StringReplace(AMarkdown, #13#10, #10, [rfReplaceAll]).Split([#10]);
    for mLine in mLines do
    begin
      mText := mLine;
      if StartsStr('```', Trim(mText)) or (Trim(mText) = '---') then
      begin
        Continue;
      end;
      while StartsStr('#', mText) do
      begin
        mText := Copy(mText, 2, MaxInt);
      end;
      mText := StringReplace(mText, '**', '', [rfReplaceAll]);
      mText := StringReplace(mText, '`', '', [rfReplaceAll]);
      mText := StringReplace(mText, '\_', '_', [rfReplaceAll]);
      if mBuilder.Length > 0 then
      begin
        mBuilder.Append(#13#10);
      end;
      mBuilder.Append(TrimLeft(mText));
    end;
    Result := Trim(mBuilder.ToString);
  finally
    mBuilder.Free;
  end;
end;

class function TRadHover.HtmlEscape(const AText: string): string;
begin
  Result := StringReplace(AText, '&', '&amp;', [rfReplaceAll]);
  Result := StringReplace(Result, '<', '&lt;', [rfReplaceAll]);
  Result := StringReplace(Result, '>', '&gt;', [rfReplaceAll]);
  Result := StringReplace(Result, #13#10, '<br>', [rfReplaceAll]);
  Result := StringReplace(Result, #10, '<br>', [rfReplaceAll]);
end;

class function TRadHover.JsonEscaped(const AText: string): string;
begin
  Result := StringReplace(AText, '\', '\\', [rfReplaceAll]);
  Result := StringReplace(Result, '"', '\"', [rfReplaceAll]);
  Result := StringReplace(Result, #13, '\r', [rfReplaceAll]);
  Result := StringReplace(Result, #10, '\n', [rfReplaceAll]);
  Result := StringReplace(Result, #9, '\t', [rfReplaceAll]);
end;

class function TRadHover.HoverHtml(const ACaption, AFileName: string; ALine: Integer;
  const ABody: string): string;
var
  mCaption, mLink, mLine: string;
begin
  mCaption := HtmlEscape(ACaption);
  mLink := '';
  if (AFileName <> '') and (ALine >= 0) then
  begin
    mLine := IntToStr(ALine + 1);
    mLink := cCrLf + #9#9#9#9#9 + '-' + cCrLf + #9#9 + '<a class="codelink" href="helpinsight:/filelink:' +
      HtmlEscape(AFileName) + '?' + mLine + ',1">' + HtmlEscape(ExtractFileName(AFileName)) + ' (' + mLine + ')</a>';
  end;
  Result := '<html>' + cCrLf + '<head>' + cCrLf + '<META http-equiv="Content-Type" content="text/html">' + cCrLf +
    '<link type="text/css" rel="Stylesheet" href="HelpInsight.css">' + cCrLf + '<title>' + mCaption + '</title>' +
    cCrLf + '</head>' + cCrLf + '<body>' + cCrLf + '<div name="main">' + cCrLf +
    '<table width="100%" cellpadding="0" cellspacing="0">' + cCrLf + '<tr>' + cCrLf + '<td nowrap="true">' + cCrLf +
    '<div class="maincaption">' + mCaption + mLink + '</div>' + cCrLf + '</td>' + cCrLf + '</tr>' + cCrLf +
    '</table>' + cCrLf + ABody + '</div>' + cCrLf + '</body>' + cCrLf + '</html>' + cCrLf;
end;

class function TRadHover.HoverCaption(const ADeclaration, AKind, AContainer, AUnitName, AFileName,
  AValue: string): string;
var
  mDecl, mUnit, mQualifier, mName, mType, mRest, mOrdinal: string;
  mHead: TRadRoutineHead;
  mPos, mFrom: Integer;
begin
  mDecl := TRadSyntax.StripSemicolons(TRadSyntax.CollapseSpaces(ADeclaration));
  // "System.Classes (Datei.inc)" bei Include-Dateien: nur die Unit.
  mUnit := AUnitName;
  mPos := Pos(' (', mUnit);
  if mPos > 0 then
  begin
    mUnit := Copy(mUnit, 1, mPos - 1);
  end;
  mQualifier := '';
  if mUnit <> '' then
  begin
    mQualifier := mUnit + '.';
  end;
  if (AContainer <> '') and (AKind <> 'enumMember') then
  begin
    mQualifier := mQualifier + AContainer + '.';
  end;
  if (AKind = 'method') or (AKind = 'constructor') or (AKind = 'routine') then
  begin
    if not TRadSyntax.ParseRoutine(mDecl, mHead) then
    begin
      Exit(mDecl);
    end;
    if Pos('.', mHead.Name) > 0 then
    begin
      // Schon qualifiziert (Kopf aus dem implementation-Teil).
      mQualifier := '';
      if mUnit <> '' then
      begin
        mQualifier := mUnit + '.';
      end;
    end;
    Exit(TRadSyntax.RoutineCaption(mHead, mQualifier));
  end;
  if (AKind = 'class') or (AKind = 'object') or (AKind = 'record') or (AKind = 'interface') or (AKind = 'helper') or
    (AKind = 'enum') or (AKind = 'type') or (AKind = 'classref') then
  begin
    mPos := TRadSyntax.PosTop(mDecl, '=', 1);
    if mPos = 0 then
    begin
      Exit('type ' + mQualifier + mDecl);
    end;
    mName := Trim(Copy(mDecl, 1, mPos - 1));
    mRest := Trim(Copy(mDecl, mPos + 1, MaxInt));
    // Wie DelphiLSP: Klassen ohne Vorfahr mit (TObject).
    if (AKind = 'class') and StartsText('class', mRest) and not StartsText('class of', mRest) and
      (Pos('(', mRest) = 0) and not SameText(mName, 'TObject') then
    begin
      mRest := mRest + '(TObject)';
    end;
    Exit('type ' + mQualifier + mName + ' = ' + mRest);
  end;
  if AKind = 'enumMember' then
  begin
    // Die Deklaration ist die Zeile ab dem Namen ("ckGreen, ckBlue);"): Name, Typ und Ordnung einzeln.
    mName := TRadSyntax.LeadingIdentifier(mDecl);
    mOrdinal := '';
    if StartsText('Ord = ', AValue) then
    begin
      mOrdinal := Trim(Copy(AValue, Length('Ord = ') + 1, MaxInt));
    end;
    if mUnit = '' then
    begin
      mUnit := ChangeFileExt(ExtractFileName(AFileName), '');
    end;
    if (AContainer <> '') and (mOrdinal <> '') and (mUnit <> '') then
    begin
      Exit('const ' + mUnit + '.' + mName + ' = ' + AContainer + '(' + mOrdinal + ')');
    end;
    Exit('const ' + mName);
  end;
  if AKind = 'constant' then
  begin
    Exit('const ' + mQualifier + mDecl);
  end;
  if AKind = 'property' then
  begin
    mRest := mDecl;
    if StartsText('class ', mRest) then
    begin
      mRest := TrimLeft(Copy(mRest, Length('class ') + 1, MaxInt));
    end;
    if StartsText('property ', mRest) then
    begin
      mRest := TrimLeft(Copy(mRest, Length('property ') + 1, MaxInt));
    end;
    // Ohne Zugriff (read, write, default …); gesucht erst hinter dem Typ.
    mFrom := TRadSyntax.PosTop(mRest, ':', 1);
    if mFrom = 0 then
    begin
      mFrom := Length(TRadSyntax.LeadingIdentifier(mRest)) + 1;
    end;
    mPos := TRadSyntax.WordPosTop(Copy(mRest, mFrom, MaxInt), cAccessWords);
    if mPos > 0 then
    begin
      mRest := TrimRight(Copy(mRest, 1, mFrom + mPos - 2));
    end;
    Exit('property ' + mQualifier + mRest);
  end;
  if (AKind = 'field') or (AKind = 'variable') or (AKind = '') then
  begin
    if TRadSyntax.NameAndType(mDecl, mName, mType) then
    begin
      Exit('var ' + mQualifier + mName + ': ' + mType);
    end;
  end;
  Result := mDecl;
end;

class function TRadHover.HoverAnswer(AResult: TJSONValue): TJSONValue;
var
  mDpcc: TJSONValue;
  mHtml, mCaption, mBody: string;
  mLines: TArray<string>;
  mIndex: Integer;
begin
  if not (AResult is TJSONObject) then
  begin
    // null: kein Hover.
    Exit(nil);
  end;
  mDpcc := TJSONObject(AResult).GetValue('dpcc');
  if (mDpcc is TJSONObject) and (TJSONObject(mDpcc).GetValue<string>('declaration', '') <> '') then
  begin
    mHtml := DpccHoverHtml(TJSONObject(mDpcc));
  end
  else
  begin
    // Ohne dpcc-Teil: erste Zeile des Klartexts als Kopfzeile, der Rest als Summary, ohne Verweis.
    mLines := StringReplace(ContentsText(TJSONObject(AResult).GetValue('contents')), #13#10, #10,
      [rfReplaceAll]).Split([#10]);
    mCaption := '';
    mBody := '';
    for mIndex := 0 to High(mLines) do
    begin
      if mCaption = '' then
      begin
        mCaption := TRadSyntax.StripSemicolons(Trim(mLines[mIndex]));
      end
      else
      begin
        mBody := mBody + mLines[mIndex] + #10;
      end;
    end;
    mBody := Trim(mBody);
    if mBody <> '' then
    begin
      mBody := '<p>' + HtmlEscape(mBody) + '</p>' + cCrLf;
    end;
    mHtml := HoverHtml(mCaption, '', -1, mBody);
  end;
  Result := TJSONObject.Create;
  TJSONObject(Result).AddPair('contents', mHtml);
end;

class function TRadHover.SignatureAnswer(AResult: TJSONValue): TJSONValue;
var
  mSignatures, mNewSignatures, mNewParameters: TJSONArray;
  mSignature, mNewSignature, mNewParameter, mDoc: TJSONObject;
  mSignatureValue: TJSONValue;
  mLabel, mHtml: string;
  mHead: TRadRoutineHead;
  mLabels, mDocs: TArray<string>;
  mIndex: Integer;
begin
  if not (AResult is TJSONObject) or not TJSONObject(AResult).TryGetValue<TJSONArray>('signatures', mSignatures) then
  begin
    Exit(nil);
  end;
  Result := TJSONObject.Create;
  try
    mNewSignatures := TJSONArray.Create;
    TJSONObject(Result).AddPair('signatures', mNewSignatures);
    for mSignatureValue in mSignatures do
    begin
      if not (mSignatureValue is TJSONObject) then
      begin
        Continue;
      end;
      mSignature := TJSONObject(mSignatureValue);
      mLabel := mSignature.GetValue<string>('label', '');
      ServerParameters(mSignature, mLabel, mLabels, mDocs);
      if TRadSyntax.ParseRoutine(mLabel, mHead) then
      begin
        // Wie DelphiLSP: Klasse bzw. Unit vor dem Namen, Gruppen aufgelöst, ohne ";" und Direktiven; Parameter
        // einzeln mit Typ.
        mLabel := TRadSyntax.RoutineCaption(mHead, SignatureQualifier(mSignature));
        if Length(mHead.Parameters) > 0 then
        begin
          mLabels := mHead.Parameters;
        end;
      end;
      mNewSignature := TJSONObject.Create;
      mNewSignatures.AddElement(mNewSignature);
      mNewSignature.AddPair('label', mLabel);
      // Ohne documentation zeigt die IDE die Hilfe nicht an; der Wert ist doppelt maskiert wie bei DelphiLSP.
      mHtml := HoverHtml('', '', -1, SignatureBody(DocumentationText(mSignature.GetValue('documentation'))));
      mDoc := TJSONObject.Create;
      mDoc.AddPair('kind', 'html');
      mDoc.AddPair('value', JsonEscaped(mHtml));
      mNewSignature.AddPair('documentation', mDoc);
      mNewParameters := TJSONArray.Create;
      mNewSignature.AddPair('parameters', mNewParameters);
      for mIndex := 0 to High(mLabels) do
      begin
        mNewParameter := TJSONObject.Create;
        mNewParameters.AddElement(mNewParameter);
        mNewParameter.AddPair('label', mLabels[mIndex]);
        mDoc := TJSONObject.Create;
        mDoc.AddPair('kind', 'xml');
        if mIndex <= High(mDocs) then
        begin
          mDoc.AddPair('value', ParameterDoc(mLabels[mIndex], mDocs[mIndex]));
        end
        else
        begin
          mDoc.AddPair('value', ParameterDoc(mLabels[mIndex], ''));
        end;
        mNewParameter.AddPair('documentation', mDoc);
      end;
    end;
    TJSONObject(Result).AddPair('activeSignature',
      TJSONNumber.Create(TJSONObject(AResult).GetValue<Integer>('activeSignature', 0)));
    TJSONObject(Result).AddPair('activeParameter',
      TJSONNumber.Create(TJSONObject(AResult).GetValue<Integer>('activeParameter', 0)));
  except
    Result.Free;
    raise;
  end;
end;

initialization
  TDpccTextTables.Add('Shell.LspServer.RadStudio.Dialect', cTexts);

end.
