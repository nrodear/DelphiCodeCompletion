unit dpcc.Common.Lsp.CompletionJson;

// CompletionItem des LSP aus TCompletionItem: die Felder unter
// data stehen als Tabelle von Schreibern in fester Reihenfolge statt als 30 if-Zweige. Das Gate NeedsData
// entscheidet wie bisher, ob data überhaupt geschrieben wird; Felder wie container oder depth allein reichen
// dafür nicht (heutiges Verhalten, siehe ToJsonOmitsDataBelowGate).

interface

uses
  System.JSON,
  dpcc.Common.Lsp.CompletionRequest;

/// <summary>CompletionItem[]; AFirstSort: sortText des ersten Eintrags (bei Teilergebnissen fortlaufend). Der
/// Aufrufer übernimmt das Array.</summary>
function CompletionItemsToJson(const AItems: TArray<TCompletionItem>; AFirstSort: Integer): TJSONArray;
/// <summary>CompletionList mit isIncomplete und den Einträgen ab AFirstSort. Der Aufrufer übernimmt das Objekt.
/// </summary>
function CompletionListToJson(const AItems: TArray<TCompletionItem>; AIncomplete: Boolean;
  AFirstSort: Integer): TJSONObject;
/// <summary>Bekommt der Eintrag ein data-Objekt? Nur mit Quelle, erwartetem Typ, Aktion, Bedingung, Bereich,
/// Ordinal, pinned, hint, Formular, Sender, Datenmenge, Freigabe oder uses-Gruppe (#469).</summary>
function NeedsData(const AItem: TCompletionItem): Boolean;

implementation

uses
  System.Generics.Collections,
  System.SysUtils,
  dpcc.Common.Documents.Contract,
  dpcc.Common.Rules.Contract,
  dpcc.Common.Lsp.Positions;

const
  /// <summary>CompletionItemTag.Deprecated des LSP (ab 3.15).</summary>
  cTagDeprecated = 1;

type
  /// <summary>Schreibt eine Gruppe von data-Feldern, wenn der Eintrag sie hat.</summary>
  TItemDataWriter = procedure(const AItem: TCompletionItem; AData: TJSONObject);

procedure WriteSource(const AItem: TCompletionItem; AData: TJSONObject);
begin
  if AItem.SourceFile = '' then
  begin
    Exit;
  end;
  AData.AddPair('file', AItem.SourceFile);
  AData.AddPair('line', TJSONNumber.Create(AItem.SourcePosition.Line));
  AData.AddPair('character', TJSONNumber.Create(AItem.SourcePosition.Character));
end;

procedure WriteExpected(const AItem: TCompletionItem; AData: TJSONObject);
begin
  if AItem.Expected = '' then
  begin
    Exit;
  end;
  AData.AddPair('expected', AItem.Expected);
  AData.AddPair('fits', TJSONBool.Create(AItem.Fits));
  // Zielvariable der Zuweisung: Das Plugin stellt sie hinter die übrigen passenden Einträge.
  if AItem.AssignTarget then
  begin
    AData.AddPair('target', TJSONBool.Create(True));
  end;
end;

procedure WriteAction(const AItem: TCompletionItem; AData: TJSONObject);
begin
  if AItem.Action <> '' then
  begin
    AData.AddPair('action', AItem.Action);
  end;
end;

// Für die dpcc-Oberfläche: Herkunft, Vererbungstiefe, Helper, Überladungen (#419, #425, #456).
procedure WriteContainer(const AItem: TCompletionItem; AData: TJSONObject);
begin
  if AItem.Container <> '' then
  begin
    AData.AddPair('container', AItem.Container);
  end;
end;

procedure WriteDepth(const AItem: TCompletionItem; AData: TJSONObject);
begin
  if AItem.Depth > 0 then
  begin
    AData.AddPair('depth', TJSONNumber.Create(AItem.Depth));
  end;
end;

procedure WriteHelper(const AItem: TCompletionItem; AData: TJSONObject);
begin
  if AItem.IsHelper then
  begin
    AData.AddPair('helper', TJSONBool.Create(True));
  end;
end;

procedure WriteParameters(const AItem: TCompletionItem; AData: TJSONObject);
begin
  if AItem.HasParameters then
  begin
    AData.AddPair('parameters', TJSONBool.Create(True));
  end;
end;

// Bedingte Deklarationen (#476).
procedure WriteCondition(const AItem: TCompletionItem; AData: TJSONObject);
begin
  if AItem.Condition <> '' then
  begin
    AData.AddPair('condition', AItem.Condition);
  end;
end;

// Zweig varianter Record-Felder (#846).
procedure WriteVariant(const AItem: TCompletionItem; AData: TJSONObject);
begin
  if AItem.VariantBranch <> '' then
  begin
    AData.AddPair('variant', AItem.VariantBranch);
  end;
end;

/// <summary>Stufe 2 der Liste (K5): Sichtbarkeit eines an der Stelle nicht sichtbaren Mitglieds.</summary>
procedure WriteHidden(const AItem: TCompletionItem; AData: TJSONObject);
begin
  if AItem.Hidden <> '' then
  begin
    AData.AddPair('hidden', AItem.Hidden);
  end;
end;

/// <summary>Sichtbarkeit von Mitgliedern (private, protected, auch strict), auch sichtbarer: Das Plugin zeichnet sie
/// als Marke am Eintrag. Allein kein Grund für data (wie container und depth).</summary>
procedure WriteVisibility(const AItem: TCompletionItem; AData: TJSONObject);
begin
  if AItem.Visibility <> '' then
  begin
    AData.AddPair('visibility', AItem.Visibility);
  end;
end;

/// <summary>Kettenvorschlag auf Stufe 2 (K7): Das Plugin zeigt die Kette als eigene Gruppe mit Marke.</summary>
procedure WriteChain(const AItem: TCompletionItem; AData: TJSONObject);
begin
  if AItem.Chain then
  begin
    AData.AddPair('chain', TJSONBool.Create(True));
  end;
end;

/// <summary>As…-Eigenschaft zur Feldart (TCompletionFieldAccessors): Das Plugin stellt sie vorn in ihre Gruppe.
/// </summary>
procedure WriteFieldKind(const AItem: TCompletionItem; AData: TJSONObject);
begin
  if AItem.FieldKind <> '' then
  begin
    AData.AddPair('fieldKind', AItem.FieldKind);
  end;
end;

/// <summary>Gebräuchlicher Grundtyp an einer Typ-Stelle: Rang in der Tabelle (TCompletionCommonTypes).</summary>
procedure WriteCommonType(const AItem: TCompletionItem; AData: TJSONObject);
begin
  if AItem.CommonType > 0 then
  begin
    AData.AddPair('commonType', TJSONNumber.Create(AItem.CommonType));
  end;
end;

procedure WriteUnavailable(const AItem: TCompletionItem; AData: TJSONObject);
begin
  if AItem.Unavailable then
  begin
    AData.AddPair('unavailable', TJSONBool.Create(True));
  end;
end;

procedure WriteScope(const AItem: TCompletionItem; AData: TJSONObject);
begin
  if AItem.Scope > 0 then
  begin
    AData.AddPair('scope', TJSONNumber.Create(AItem.Scope));
  end;
end;

// Aufzählungen und Mengen (#448).
procedure WriteOrdinal(const AItem: TCompletionItem; AData: TJSONObject);
begin
  if AItem.Ordinal > 0 then
  begin
    AData.AddPair('ordinal', TJSONNumber.Create(AItem.Ordinal));
  end;
end;

procedure WriteSetOf(const AItem: TCompletionItem; AData: TJSONObject);
begin
  if AItem.SetOf = '' then
  begin
    Exit;
  end;
  AData.AddPair('setOf', AItem.SetOf);
  AData.AddPair('checked', TJSONBool.Create(AItem.SetChecked));
  AData.AddPair('setRange', TLspPositions.RangeToJson(AItem.SetRange));
end;

// Verknüpfte Platzhalter in den weiteren Änderungen (#473).
procedure WriteLinked(const AItem: TCompletionItem; AData: TJSONObject);
begin
  if AItem.LinkedEdits then
  begin
    AData.AddPair('linkedEdits', TJSONBool.Create(True));
  end;
end;

// case vervollständigen (#449).
procedure WritePinned(const AItem: TCompletionItem; AData: TJSONObject);
begin
  if AItem.Pinned then
  begin
    AData.AddPair('pinned', TJSONBool.Create(True));
  end;
end;

procedure WriteCount(const AItem: TCompletionItem; AData: TJSONObject);
begin
  if AItem.Count > 0 then
  begin
    AData.AddPair('count', TJSONNumber.Create(AItem.Count));
  end;
end;

// Unbekannter Name (#471).
procedure WriteUnknown(const AItem: TCompletionItem; AData: TJSONObject);
begin
  if AItem.Unknown <> '' then
  begin
    AData.AddPair('unknown', AItem.Unknown);
  end;
end;

// Interface implementieren (#466).
procedure WriteBatch(const AItem: TCompletionItem; AData: TJSONObject);
begin
  if AItem.Batch then
  begin
    AData.AddPair('batch', TJSONBool.Create(True));
  end;
end;

procedure WriteHint(const AItem: TCompletionItem; AData: TJSONObject);
begin
  if AItem.Hint then
  begin
    AData.AddPair('hint', TJSONBool.Create(True));
  end;
end;

// Komponenten aus dem Formular (#455).
procedure WriteForm(const AItem: TCompletionItem; AData: TJSONObject);
begin
  if AItem.Form <> '' then
  begin
    AData.AddPair('form', AItem.Form);
  end;
end;

procedure WriteByType(const AItem: TCompletionItem; AData: TJSONObject);
begin
  if AItem.ByType then
  begin
    AData.AddPair('byType', TJSONBool.Create(True));
  end;
end;

// Sender mit Typumwandlung (#480).
procedure WriteSender(const AItem: TCompletionItem; AData: TJSONObject);
begin
  if AItem.Sender = '' then
  begin
    Exit;
  end;
  AData.AddPair('sender', AItem.Sender);
  AData.AddPair('senderOf', AItem.SenderOf);
end;

// Typkonvertierung (#490): Umwandlungseintrag und Hinweis bei Gleitkomma nach Ganzzahl.
procedure WriteConversion(const AItem: TCompletionItem; AData: TJSONObject);
begin
  if AItem.Conversion <> '' then
  begin
    AData.AddPair('conversion', AItem.Conversion);
    AData.AddPair('convertFrom', AItem.ConvertFrom);
  end;
  if AItem.Lossy <> '' then
  begin
    AData.AddPair('lossy', AItem.Lossy);
  end;
end;

// Alle Felder zuweisen (#491): Zeilen für die Liste mit Kontrollkästchen.
procedure WriteAssignments(const AItem: TCompletionItem; AData: TJSONObject);
var
  mLines: TJSONArray;
  mLine: TJSONObject;
  mAssignment: TCompletionAssignment;
begin
  if Length(AItem.Assignments) = 0 then
  begin
    Exit;
  end;
  mLines := TJSONArray.Create;
  AData.AddPair('assign', mLines);
  for mAssignment in AItem.Assignments do
  begin
    mLine := TJSONObject.Create;
    mLine.AddPair('name', mAssignment.Name);
    mLine.AddPair('detail', mAssignment.Detail);
    mLine.AddPair('text', mAssignment.Text);
    mLines.AddElement(mLine);
  end;
end;

// Feld- und Parameternamen (#461).
procedure WriteDataSet(const AItem: TCompletionItem; AData: TJSONObject);
begin
  if AItem.DataSet = '' then
  begin
    Exit;
  end;
  AData.AddPair('dataSet', AItem.DataSet);
  if AItem.DataSource <> '' then
  begin
    AData.AddPair('dataSource', AItem.DataSource);
  end;
end;

// Freigabe absichern (#489).
procedure WriteGuard(const AItem: TCompletionItem; AData: TJSONObject);
begin
  if AItem.Guard <> '' then
  begin
    AData.AddPair('guard', AItem.Guard);
  end;
end;

procedure WriteUnit(const AItem: TCompletionItem; AData: TJSONObject);
begin
  if AItem.UnitName <> '' then
  begin
    AData.AddPair('unit', AItem.UnitName);
  end;
end;

/// <summary>Exception-Klassen (#483): Gruppe und früherer Zweig, der die Klasse schon fängt.</summary>
procedure WriteException(const AItem: TCompletionItem; AData: TJSONObject);
begin
  if AItem.ExceptionGroup <> '' then
  begin
    AData.AddPair('exceptionGroup', AItem.ExceptionGroup);
  end;
  if AItem.Unreachable <> '' then
  begin
    AData.AddPair('unreachable', AItem.Unreachable);
  end;
end;

/// <summary>Mitglied eines with-Objekts (#481): Ausdruck und verdeckte Namen.</summary>
procedure WriteWith(const AItem: TCompletionItem; AData: TJSONObject);
var
  mShadows: TJSONArray;
  mText: string;
begin
  if AItem.WithOrigin = '' then
  begin
    Exit;
  end;
  AData.AddPair('withOrigin', AItem.WithOrigin);
  if Length(AItem.WithShadows) = 0 then
  begin
    Exit;
  end;
  mShadows := TJSONArray.Create;
  AData.AddPair('withShadows', mShadows);
  for mText in AItem.WithShadows do
  begin
    mShadows.Add(mText);
  end;
end;

procedure WriteHides(const AItem: TCompletionItem; AData: TJSONObject);
var
  mHides: TJSONArray;
  mText: string;
begin
  if Length(AItem.Hides) = 0 then
  begin
    Exit;
  end;
  mHides := TJSONArray.Create;
  AData.AddPair('hides', mHides);
  for mText in AItem.Hides do
  begin
    mHides.Add(mText);
  end;
end;

procedure WriteOverloads(const AItem: TCompletionItem; AData: TJSONObject);
var
  mOverloads: TJSONArray;
  mPosition: TTextPosition;
begin
  if Length(AItem.Overloads) = 0 then
  begin
    Exit;
  end;
  mOverloads := TJSONArray.Create;
  AData.AddPair('overloads', mOverloads);
  for mPosition in AItem.Overloads do
  begin
    mOverloads.AddElement(TJSONObject.Create.AddPair('line', TJSONNumber.Create(mPosition.Line))
      .AddPair('character', TJSONNumber.Create(mPosition.Character)));
  end;
end;

/// <summary>Typargument (#450): typeParam, constraint, constraintHint, hiddenKinds.</summary>
procedure WriteTypeArg(const AItem: TCompletionItem; AData: TJSONObject);
begin
  if AItem.TypeParam = '' then
  begin
    Exit;
  end;
  AData.AddPair('typeParam', AItem.TypeParam);
  if AItem.Constraint <> '' then
  begin
    AData.AddPair('constraint', AItem.Constraint);
  end;
  if AItem.ConstraintHint <> '' then
  begin
    AData.AddPair('constraintHint', AItem.ConstraintHint);
  end;
  if AItem.HiddenKinds <> '' then
  begin
    AData.AddPair('hiddenKinds', AItem.HiddenKinds);
  end;
end;

/// <summary>Gebundene Typparameter (#450) für completionItem/resolve.</summary>
procedure WriteBindings(const AItem: TCompletionItem; AData: TJSONObject);
var
  mBindings: TJSONArray;
  mText: string;
begin
  if Length(AItem.Bindings) = 0 then
  begin
    Exit;
  end;
  mBindings := TJSONArray.Create;
  AData.AddPair('bindings', mBindings);
  for mText in AItem.Bindings do
  begin
    mBindings.Add(mText);
  end;
end;

procedure WriteUses(const AItem: TCompletionItem; AData: TJSONObject);
var
  mList: TJSONArray;
  mText: string;
begin
  if AItem.UsesGroup = '' then
  begin
    // Unit als Eintrag der Bezeichnerliste: gefiltert wird ab dem passenden Namensteil ("SysUtils").
    if AItem.UsesFilter <> '' then
    begin
      AData.AddPair('usesFilter', AItem.UsesFilter);
    end;
    Exit;
  end;
  AData.AddPair('usesGroup', AItem.UsesGroup);
  AData.AddPair('usesFilter', AItem.UsesFilter);
  if AItem.UsesElsewhere <> '' then
  begin
    AData.AddPair('usesElsewhere', AItem.UsesElsewhere);
  end;
  if AItem.UsesCycle <> '' then
  begin
    AData.AddPair('usesCycle', AItem.UsesCycle);
  end;
  mList := TJSONArray.Create;
  AData.AddPair('usesTypes', mList);
  for mText in AItem.UsesTypes do
  begin
    mList.Add(mText);
  end;
  AData.AddPair('usesTypeCount', TJSONNumber.Create(AItem.UsesTypeCount));
  if Length(AItem.UsesHidden) > 0 then
  begin
    mList := TJSONArray.Create;
    AData.AddPair('usesHidden', mList);
    for mText in AItem.UsesHidden do
    begin
      mList.Add(mText);
    end;
  end;
end;

procedure WriteInherited(const AItem: TCompletionItem; AData: TJSONObject);
var
  mList: TJSONArray;
  mText: string;
begin
  if AItem.InheritedMatch <> '' then
  begin
    AData.AddPair('inheritedMatch', AItem.InheritedMatch);
  end;
  if Length(AItem.InheritedAbstract) > 0 then
  begin
    mList := TJSONArray.Create;
    AData.AddPair('inheritedAbstract', mList);
    for mText in AItem.InheritedAbstract do
    begin
      mList.Add(mText);
    end;
  end;
end;

procedure WriteSameName(const AItem: TCompletionItem; AData: TJSONObject);
var
  mList: TJSONArray;
  mText: string;
begin
  if Length(AItem.SameNameUnits) = 0 then
  begin
    Exit;
  end;
  if AItem.SameNameActive then
  begin
    AData.AddPair('sameNameActive', TJSONBool.Create(True));
  end;
  if AItem.SameNameOf <> '' then
  begin
    AData.AddPair('sameNameOf', AItem.SameNameOf);
    AData.AddPair('sameNameInsert', AItem.SameNameInsert);
  end;
  mList := TJSONArray.Create;
  AData.AddPair('sameNameUnits', mList);
  for mText in AItem.SameNameUnits do
  begin
    mList.Add(mText);
  end;
  if Length(AItem.SameNameHidden) > 0 then
  begin
    mList := TJSONArray.Create;
    AData.AddPair('sameNameHidden', mList);
    for mText in AItem.SameNameHidden do
    begin
      mList.Add(mText);
    end;
  end;
end;

/// <summary>Attribut nach "[" (#465).</summary>
procedure WriteAttribute(const AItem: TCompletionItem; AData: TJSONObject);
begin
  if AItem.Attribute then
  begin
    AData.AddPair('attribute', TJSONBool.Create(True));
  end;
end;

/// <summary>Gerüst einer anonymen Methode (#468): erwarteter Methodenreferenztyp.</summary>
procedure WriteMethodRef(const AItem: TCompletionItem; AData: TJSONObject);
begin
  if AItem.MethodRef <> '' then
  begin
    AData.AddPair('methodRef', AItem.MethodRef);
  end;
end;

const
  /// <summary>Reihenfolge der Felder unter data; das Plugin liest nach Namen, die Golden-Tests nach Text.
  /// </summary>
  cDataWriters: array[0..42] of TItemDataWriter = (WriteSource, WriteExpected, WriteAction, WriteContainer,
    WriteDepth, WriteHelper, WriteParameters, WriteCondition, WriteVariant, WriteUnavailable, WriteScope, WriteOrdinal,
    WriteSetOf, WriteLinked, WritePinned, WriteCount, WriteUnknown, WriteBatch, WriteHint, WriteForm, WriteByType,
      WriteSender,
    WriteConversion, WriteAssignments, WriteDataSet, WriteGuard, WriteUnit, WriteHides, WriteOverloads, WriteTypeArg,
    WriteBindings, WriteUses, WriteInherited, WriteSameName, WriteAttribute,
    WriteMethodRef, WriteWith, WriteException, WriteHidden, WriteVisibility, WriteCommonType, WriteChain,
    WriteFieldKind);

function NeedsData(const AItem: TCompletionItem): Boolean;
begin
  Result := (AItem.SourceFile <> '') or (AItem.Expected <> '') or (AItem.Action <> '') or (AItem.Condition <> '') or
    (AItem.VariantBranch <> '') or (AItem.Scope > 0) or (AItem.Ordinal > 0) or AItem.Pinned or AItem.LinkedEdits or
    AItem.Hint or (AItem.Form <> '') or
    (AItem.Sender <> '') or (AItem.DataSet <> '') or (AItem.Guard <> '') or (AItem.TypeParam <> '') or
    (Length(AItem.Bindings) > 0) or (AItem.Conversion <> '') or (AItem.Lossy <> '') or
    (Length(AItem.Assignments) > 0) or (AItem.UsesGroup <> '') or (AItem.UsesFilter <> '') or
    (AItem.InheritedMatch <> '') or
    (Length(AItem.InheritedAbstract) > 0) or (Length(AItem.SameNameUnits) > 0) or AItem.Attribute or
    (AItem.MethodRef <> '') or (AItem.ExceptionGroup <> '') or (AItem.Unreachable <> '') or (AItem.Hidden <> '') or
    (AItem.CommonType > 0) or AItem.Chain or (AItem.FieldKind <> '');
end;

function EditToJson(const AEdit: TRuleEdit): TJSONObject;
begin
  Result := TJSONObject.Create;
  Result.AddPair('range', TLspPositions.RangeToJson(AEdit.Range));
  Result.AddPair('newText', AEdit.NewText);
end;

/// <summary>additionalTextEdits von AItem nach AResult; ohne Zusatzänderungen nichts.</summary>
procedure AddEditsJson(AResult: TJSONObject; const AItem: TCompletionItem);
var
  mEdits: TJSONArray;
  mEdit: TRuleEdit;
begin
  if Length(AItem.AdditionalEdits) = 0 then
  begin
    Exit;
  end;
  mEdits := TJSONArray.Create;
  AResult.AddPair('additionalTextEdits', mEdits);
  for mEdit in AItem.AdditionalEdits do
  begin
    mEdits.AddElement(EditToJson(mEdit));
  end;
end;

/// <summary>Befehl nach dem Übernehmen (#473), etwa resourcestring in eine andere Unit schreiben; ohne Befehl
/// nichts.</summary>
procedure AddCommandJson(AResult: TJSONObject; const AItem: TCompletionItem);
var
  mCommand: TJSONObject;
  mArguments: TJSONArray;
  mArgument: string;
begin
  if AItem.Command = '' then
  begin
    Exit;
  end;
  mCommand := TJSONObject.Create;
  mCommand.AddPair('title', AItem.CommandTitle);
  mCommand.AddPair('command', AItem.Command);
  mArguments := TJSONArray.Create;
  for mArgument in AItem.CommandArguments do
  begin
    mArguments.Add(mArgument);
  end;
  mCommand.AddPair('arguments', mArguments);
  AResult.AddPair('command', mCommand);
end;

/// <summary>tags [1] (CompletionItemTag.Deprecated) bei veralteten Deklarationen: Editoren streichen den Eintrag
/// durch, dpcc zeigt rechts „deprecated“; sonst nichts. Der RAD-Studio-Dialekt baut seine Einträge selbst (DCC_Flags).
/// </summary>
procedure AddTagsJson(AResult: TJSONObject; const AItem: TCompletionItem);
var
  mTags: TJSONArray;
begin
  if not AItem.Deprecated then
  begin
    Exit;
  end;
  mTags := TJSONArray.Create;
  mTags.AddElement(TJSONNumber.Create(cTagDeprecated));
  AResult.AddPair('tags', mTags);
end;

/// <summary>data mit den Merkmalen für dpcc; ohne Merkmale nichts.</summary>
procedure AddDataJson(AResult: TJSONObject; const AItem: TCompletionItem);
var
  mData: TJSONObject;
  mWriter: TItemDataWriter;
begin
  if not NeedsData(AItem) then
  begin
    Exit;
  end;
  mData := TJSONObject.Create;
  for mWriter in cDataWriters do
  begin
    mWriter(AItem, mData);
  end;
  AResult.AddPair('data', mData);
end;

function ItemToJson(const AItem: TCompletionItem; ASort: Integer): TJSONObject;
begin
  Result := TJSONObject.Create;
  Result.AddPair('label', AItem.Name);
  Result.AddPair('kind', TJSONNumber.Create(AItem.Kind));
  if AItem.Detail <> '' then
  begin
    Result.AddPair('detail', AItem.Detail);
  end;
  AddTagsJson(Result, AItem);
  if AItem.FilterText <> '' then
  begin
    Result.AddPair('filterText', AItem.FilterText);
  end;
  if AItem.HasTextEdit then
  begin
    Result.AddPair('textEdit', EditToJson(AItem.TextEdit));
  end
  else if AItem.InsertText <> '' then
  begin
    Result.AddPair('insertText', AItem.InsertText);
  end;
  // Code-Vorlagen mit Platzhaltern (#51): InsertTextFormat.Snippet.
  if AItem.Snippet then
  begin
    Result.AddPair('insertTextFormat', TJSONNumber.Create(2));
  end;
  AddEditsJson(Result, AItem);
  AddCommandJson(Result, AItem);
  // Reihenfolge wie geliefert: beste Punktzahl, dann nächster Gültigkeitsbereich.
  Result.AddPair('sortText', Format('%.5d', [ASort]));
  // Schlüsselwort am Anfang einer Deklaration: vorzuwählen, vor den Bezeichnern daneben.
  if AItem.Preselect then
  begin
    Result.AddPair('preselect', TJSONBool.Create(True));
  end;
  AddDataJson(Result, AItem);
end;

function CompletionItemsToJson(const AItems: TArray<TCompletionItem>; AFirstSort: Integer): TJSONArray;
var
  mIndex: Integer;
begin
  Result := TJSONArray.Create;
  for mIndex := 0 to High(AItems) do
  begin
    Result.AddElement(ItemToJson(AItems[mIndex], AFirstSort + mIndex));
  end;
end;

function CompletionListToJson(const AItems: TArray<TCompletionItem>; AIncomplete: Boolean;
  AFirstSort: Integer): TJSONObject;
begin
  Result := TJSONObject.Create;
  Result.AddPair('isIncomplete', TJSONBool.Create(AIncomplete));
  Result.AddPair('items', CompletionItemsToJson(AItems, AFirstSort));
end;

end.
