unit dpcc.Common.Lsp.CompletionJson;

// CompletionItem des LSP aus TCompletionItem: die Felder unter
// data stehen als Tabelle von Schreibern in fester Reihenfolge statt als 30 if-Zweige. Das Gate NeedsData
// entscheidet wie bisher, ob data überhaupt geschrieben wird; Felder wie container oder depth allein reichen
// dafür nicht (heutiges Verhalten, siehe ToJsonOmitsDataBelowGate).
// Form für fremde Clients (E2.4, AdaptCompletionForClient): Die fertige Liste bekommt für das Profil Generic
// labelDetails, InsertReplaceEdit, filterText nach dem Getippten und nur die Arten und tags, die der Client kennt;
// Plugin und RAD Studio bekommen sie unverändert.

interface

uses
  System.JSON,
  dpcc.Common.Documents.Contract,
  dpcc.Common.Lsp.ClientProfile,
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
/// <summary>Form der Liste AList für fremde Clients (Profil Generic, E2.4); für Plugin und RAD Studio bleibt sie,
/// wie sie ist. ALine ist die Zeile des Cursors, APosition der Cursor.
/// - filterText: Beginnt ein textEdit links vom getippten Wort und fehlt filterText, bekommt der Eintrag den Text
///   davor plus seinen Namen. Editoren mit eigenem Präfixfilter (VS Code) vergleichen das Getippte ab dem Anfang
///   des Bereichs und verwürfen ihn sonst.
/// - InsertReplaceEdit (mit insertReplaceSupport): Endet der Bereich am Cursor mitten in einem Wort, nennt replace
///   den Bereich bis zum Wortende, insert bleibt der Bereich des Servers. Bereiche, die schon über den Cursor
///   hinausreichen, bleiben ein TextEdit.
/// - labelDetails (mit labelDetailsSupport): detail "(…)" bei Routinen mit Parametern; description der Typ bzw.
///   "+ Unit" bei Einträgen, die die Unit in die uses-Klausel schreiben.
/// - filterText nach dem Getippten (Bereich ab dem Wortanfang): Einträge, die ein Sammler über das Getippte fand,
///   bekommen das Getippte plus den Rest des Namens hinter der Fundstelle; ein Name, der nur in der Schreibweise
///   anders beginnt, die getippte Schreibweise. So bewertet VS Code alle Einträge gleich, und sortText gilt.
/// - kind nur aus completionItemKind.valueSet (ohne: 1 bis 18), tags nur mit tagSupport, sonst deprecated mit
///   deprecatedSupport.</summary>
procedure AdaptCompletionForClient(AList: TJSONValue; const ALine: string; const APosition: TTextPosition;
  const ACaps: TClientCaps);
/// <summary>kind und tags eines Eintrags aus completionItem/resolve wie in AdaptCompletionForClient; für Plugin und
/// RAD Studio nichts.</summary>
procedure AdaptResolvedItemForClient(AItem: TJSONValue; const ACaps: TClientCaps);

implementation

uses
  System.Character,
  System.Generics.Collections,
  System.SysUtils,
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

const
  /// <summary>Längste description in labelDetails; längere Texte (etwa die Erklärung einer Direktive) bleiben nur
  /// in detail.</summary>
  cMaxLabelDescription = 40;
  /// <summary>labelDetails.detail einer Routine mit Parametern.</summary>
  cParametersHint = '(…)';
  /// <summary>Endung von detail bei Einträgen, die ihre Unit in die uses-Klausel schreiben, je Sprache der
  /// Servertexte (TCompletionCollectorText.AddToUses in dpcc.Common.Lsp.CompletionCollector.OtherUnits); das Plugin
  /// erkennt sie ebenso (dpcc.Core.Completion.Presentation).</summary>
  cUsesSuffixes: array[0..1] of string = (' (uses ergänzen)', ' (add to uses)'); // german-ok: Text des Servers

function IsWordChar(AChar: Char): Boolean;
begin
  Result := AChar.IsLetterOrDigit or (AChar = '_');
end;

/// <summary>Spalten (ab 0) des Wortes um die Spalte ACharacter in ALine: AStart am ersten Zeichen, AStop hinter dem
/// letzten; ohne Wort beide gleich ACharacter.</summary>
procedure WordBounds(const ALine: string; ACharacter: Integer; out AStart, AStop: Integer);
begin
  AStart := ACharacter;
  if AStart > Length(ALine) then
  begin
    AStart := Length(ALine);
  end;
  if AStart < 0 then
  begin
    AStart := 0;
  end;
  AStop := AStart;
  while (AStart > 0) and IsWordChar(ALine[AStart]) do
  begin
    Dec(AStart);
  end;
  while (AStop < Length(ALine)) and IsWordChar(ALine[AStop + 1]) do
  begin
    Inc(AStop);
  end;
end;

/// <summary>InsertReplaceEdit des LSP aus dem Text und den beiden Bereichen.</summary>
function InsertReplaceJson(const ANewText: string; const AInsert, AReplace: TTextRange): TJSONObject;
begin
  Result := TJSONObject.Create;
  Result.AddPair('newText', ANewText);
  Result.AddPair('insert', TLspPositions.RangeToJson(AInsert));
  Result.AddPair('replace', TLspPositions.RangeToJson(AReplace));
end;

/// <summary>filterText und InsertReplaceEdit für einen Eintrag mit textEdit in der Zeile des Cursors; das Wort um
/// den Cursor reicht von AWordStart bis AWordStop.</summary>
procedure AdaptEditForClient(AItem: TJSONObject; const ALine: string; const APosition: TTextPosition;
  AWordStart, AWordStop: Integer; AInsertReplace: Boolean);
var
  mEdit: TJSONObject;
  mRange, mReplace: TTextRange;
  mLabel, mNewText: string;
begin
  if not (AItem.GetValue('textEdit') is TJSONObject) then
  begin
    Exit;
  end;
  mEdit := TJSONObject(AItem.GetValue('textEdit'));
  if not (mEdit.GetValue('range') is TJSONObject) then
  begin
    Exit;
  end;
  mRange := TLspPositions.ReadRange(mEdit.GetValue('range'));
  // Nur einzeilige Bereiche um den Cursor: Dort filtert der Editor mit dem Text ab dem Anfang des Bereichs.
  if (mRange.StartPos.Line <> APosition.Line) or (mRange.EndPos.Line <> APosition.Line) or
    (mRange.StartPos.Character > APosition.Character) or (mRange.EndPos.Character < APosition.Character) then
  begin
    Exit;
  end;
  if (mRange.StartPos.Character < AWordStart) and (AItem.GetValue('filterText') = nil) and
    AItem.TryGetValue<string>('label', mLabel) then
  begin
    AItem.AddPair('filterText',
      Copy(ALine, mRange.StartPos.Character + 1, AWordStart - mRange.StartPos.Character) + mLabel);
  end;
  if AInsertReplace and (mRange.EndPos.Character = APosition.Character) and (AWordStop > APosition.Character) then
  begin
    mReplace := mRange;
    mReplace.EndPos.Character := AWordStop;
    mNewText := mEdit.GetValue<string>('newText', '');
    AItem.RemovePair('textEdit').Free;
    AItem.AddPair('textEdit', InsertReplaceJson(mNewText, mRange, mReplace));
  end;
end;

/// <summary>Unit eines Eintrags, der sie in die uses-Klausel schreibt, aus seinem ADetail ("System.Classes (add to
/// uses)"); '' bei anderen Einträgen.</summary>
function ImportedUnit(AItem: TJSONObject; const ADetail: string): string;
var
  mSuffix: string;
begin
  Result := '';
  if not (AItem.GetValue('additionalTextEdits') is TJSONArray) then
  begin
    Exit;
  end;
  for mSuffix in cUsesSuffixes do
  begin
    if ADetail.EndsWith(mSuffix) then
    begin
      Exit(Copy(ADetail, 1, Length(ADetail) - Length(mSuffix)));
    end;
  end;
end;

/// <summary>labelDetails aus detail und data: "(…)" bei Routinen mit Parametern, rechts der Typ bzw. "+ Unit" bei
/// Einträgen, die die Unit in die uses-Klausel schreiben. Ohne beides nichts.</summary>
procedure AddLabelDetails(AItem: TJSONObject);
var
  mData, mDetails: TJSONObject;
  mDetail, mUnit, mDescription: string;
  mParameters: Boolean;
begin
  if AItem.GetValue('labelDetails') <> nil then
  begin
    Exit;
  end;
  mData := nil;
  if AItem.GetValue('data') is TJSONObject then
  begin
    mData := TJSONObject(AItem.GetValue('data'));
  end;
  mParameters := (mData <> nil) and (mData.GetValue('parameters') is TJSONBool) and
    TJSONBool(mData.GetValue('parameters')).AsBoolean;
  mDescription := '';
  if not AItem.TryGetValue<string>('detail', mDetail) then
  begin
    mDetail := '';
  end;
  mUnit := ImportedUnit(AItem, mDetail);
  if mUnit <> '' then
  begin
    mDescription := '+ ' + mUnit;
  end
  else if (Length(mDetail) <= cMaxLabelDescription) and (mDetail.IndexOfAny([#10, #13]) < 0) then
  begin
    mDescription := mDetail;
  end;
  if (mDescription = '') and not mParameters then
  begin
    Exit;
  end;
  mDetails := TJSONObject.Create;
  AItem.AddPair('labelDetails', mDetails);
  if mParameters then
  begin
    mDetails.AddPair('detail', cParametersHint);
  end;
  if mDescription <> '' then
  begin
    mDetails.AddPair('description', mDescription);
  end;
end;

/// <summary>Spalte, ab der der Editor das Getippte mit dem Eintrag vergleicht: Anfang des einzeiligen Bereichs von
/// textEdit in der Zeile des Cursors, ohne textEdit der Wortanfang AWordStart; -1 bei anderen Bereichen.</summary>
function FilterStart(AItem: TJSONObject; const APosition: TTextPosition; AWordStart: Integer): Integer;
var
  mEdit: TJSONObject;
  mRangeValue: TJSONValue;
  mRange: TTextRange;
begin
  if not (AItem.GetValue('textEdit') is TJSONObject) then
  begin
    Exit(AWordStart);
  end;
  mEdit := TJSONObject(AItem.GetValue('textEdit'));
  mRangeValue := mEdit.GetValue('range');
  if mRangeValue = nil then
  begin
    mRangeValue := mEdit.GetValue('insert');
  end;
  if not (mRangeValue is TJSONObject) then
  begin
    Exit(-1);
  end;
  mRange := TLspPositions.ReadRange(mRangeValue);
  if (mRange.StartPos.Line <> APosition.Line) or (mRange.EndPos.Line <> APosition.Line) or
    (mRange.StartPos.Character > APosition.Character) then
  begin
    Exit(-1);
  end;
  Result := mRange.StartPos.Character;
end;

/// <summary>Ein Name, wie ihn die Sammler liefern: nur Wortzeichen, Punkte und &amp; (keine Aktion wie „var Year:
/// Word anlegen“, kein TList&lt;T&gt;).</summary>
function IsPlainName(const ALabel: string): Boolean;
var
  mChar: Char;
begin
  Result := ALabel <> '';
  for mChar in ALabel do
  begin
    if not (IsWordChar(mChar) or (mChar = '.') or (mChar = '&')) then
    begin
      Exit(False);
    end;
  end;
end;

/// <summary>Was in ALabel hinter dem Fund von ATyped steht (Groß-/Kleinschreibung egal): erst als zusammenhängendes
/// Stück, sonst Zeichen für Zeichen (unscharfer Treffer wie "ALC" in AnsiLowerCase); False ohne Fund.</summary>
function RestAfterMatch(const ALabel, ATyped: string; out ARest: string): Boolean;
var
  mLabel, mTyped: string;
  mAt, mIndex, mNext: Integer;
begin
  mLabel := AnsiLowerCase(ALabel);
  mTyped := AnsiLowerCase(ATyped);
  mAt := Pos(mTyped, mLabel);
  if mAt > 0 then
  begin
    ARest := Copy(ALabel, mAt + Length(mTyped), MaxInt);
    Exit(True);
  end;
  mNext := 1;
  for mIndex := 1 to Length(mTyped) do
  begin
    mAt := Pos(string(mTyped[mIndex]), mLabel, mNext);
    if mAt = 0 then
    begin
      Exit(False);
    end;
    mNext := mAt + 1;
  end;
  ARest := Copy(ALabel, mNext, MaxInt);
  Result := True;
end;

/// <summary>filterText nach dem Getippten ATyped (Anfang des Wortes AWord bis zum Cursor). VS Code bewertet jeden
/// Eintrag selbst (das Getippte gegen filterText, sonst gegen label) und nimmt sortText nur bei gleicher Bewertung;
/// ein filterText gleich dem Getippten gilt dort als voller Treffer, abweichende Groß-/Kleinschreibung kostet.
/// Deshalb bekommt ein Eintrag, den ein Sammler über das Getippte fand (filterText = das Getippte, der Name beginnt
/// nicht damit), das Getippte plus den Rest des Namens hinter der Fundstelle: AnsiLowerCase bei "Lower" wird
/// "LowerCase", bsrLower (Fund am Ende) "Lower bsrLower", damit er nicht als voller Treffer gilt. Ein Name oder
/// filterText, der nur in der Schreibweise anders beginnt, bekommt die getippte
/// Schreibweise. So bewertet der Editor alle gleich, die Reihenfolge des Servers gilt, und beim Weitertippen passen
/// die Einträge weiter. Andere eigene Filtertexte (override …, Aktionen, Direktiven) bleiben.</summary>
procedure AlignFilterText(AItem: TJSONObject; const ATyped, AWord: string);
var
  mLabel, mFilter, mRest, mNew: string;
begin
  if not AItem.TryGetValue<string>('label', mLabel) then
  begin
    Exit;
  end;
  if AItem.TryGetValue<string>('filterText', mFilter) then
  begin
    if (SameText(mFilter, ATyped) or SameText(mFilter, AWord)) and IsPlainName(mLabel) and
      not mLabel.StartsWith(mFilter, True) then
    begin
      if not RestAfterMatch(mLabel, ATyped, mRest) then
      begin
        mRest := mLabel;
      end;
      mNew := ATyped + mRest;
      // Endet der Name mit dem Getippten (bsrLower bei "Lower"), wäre das ein voller Treffer vor dem Anfangstreffer
      // LowerCase; voll trifft nur ein Name, der genau so heißt. Der Name dahinter hält den filterText länger.
      if mRest = '' then
      begin
        mNew := ATyped + ' ' + mLabel;
      end;
    end
    else if mFilter.StartsWith(ATyped, True) and not mFilter.StartsWith(ATyped) then
    begin
      mNew := ATyped + Copy(mFilter, Length(ATyped) + 1, MaxInt);
    end
    else
    begin
      Exit;
    end;
    AItem.RemovePair('filterText').Free;
  end
  else if mLabel.StartsWith(ATyped, True) and not mLabel.StartsWith(ATyped) then
  begin
    mNew := ATyped + Copy(mLabel, Length(ATyped) + 1, MaxInt);
  end
  else
  begin
    Exit;
  end;
  // Ein Name, der genau so beginnt wie getippt, braucht keinen filterText.
  if mNew <> mLabel then
  begin
    AItem.AddPair('filterText', mNew);
  end;
end;

/// <summary>AValue steht in AValues.</summary>
function HasValue(const AValues: TArray<Integer>; AValue: Integer): Boolean;
var
  mValue: Integer;
begin
  for mValue in AValues do
  begin
    if mValue = AValue then
    begin
      Exit(True);
    end;
  end;
  Result := False;
end;

/// <summary>kind nur aus dem valueSet des Clients (F2); tags nur mit tagSupport und dessen valueSet, sonst
/// deprecated mit deprecatedSupport (F3).</summary>
procedure AdaptKindAndTags(AItem: TJSONObject; const ACaps: TClientCaps);
var
  mKind: Integer;
  mTags, mKept: TJSONArray;
  mTag: TJSONValue;
  mDeprecated, mKeptDeprecated, mAllowed: Boolean;
  mValue: Integer;
begin
  if AItem.GetValue('kind') is TJSONNumber then
  begin
    mKind := TJSONNumber(AItem.GetValue('kind')).AsInt;
    if ACaps.CompletionKindFor(mKind) <> mKind then
    begin
      AItem.RemovePair('kind').Free;
      AItem.AddPair('kind', TJSONNumber.Create(ACaps.CompletionKindFor(mKind)));
    end;
  end;
  if not (AItem.GetValue('tags') is TJSONArray) then
  begin
    Exit;
  end;
  mTags := TJSONArray(AItem.GetValue('tags'));
  mDeprecated := False;
  mKeptDeprecated := False;
  mKept := TJSONArray.Create;
  try
    for mTag in mTags do
    begin
      if not (mTag is TJSONNumber) then
      begin
        Continue;
      end;
      mValue := TJSONNumber(mTag).AsInt;
      mDeprecated := mDeprecated or (mValue = cTagDeprecated);
      mAllowed := ACaps.CompletionTagSupport and ((ACaps.CompletionTags = nil) or
        HasValue(ACaps.CompletionTags, mValue));
      if mAllowed then
      begin
        mKept.AddElement(TJSONNumber.Create(mValue));
        mKeptDeprecated := mKeptDeprecated or (mValue = cTagDeprecated);
      end;
    end;
    if mKept.Count = mTags.Count then
    begin
      Exit;
    end;
    AItem.RemovePair('tags').Free;
    if mKept.Count > 0 then
    begin
      AItem.AddPair('tags', mKept);
      mKept := nil;
    end;
  finally
    mKept.Free;
  end;
  if mDeprecated and not mKeptDeprecated and ACaps.CompletionDeprecated and (AItem.GetValue('deprecated') = nil) then
  begin
    AItem.AddPair('deprecated', TJSONBool.Create(True));
  end;
end;

procedure AdaptResolvedItemForClient(AItem: TJSONValue; const ACaps: TClientCaps);
begin
  if ACaps.Legacy or not (AItem is TJSONObject) then
  begin
    Exit;
  end;
  AdaptKindAndTags(TJSONObject(AItem), ACaps);
end;

procedure AdaptCompletionForClient(AList: TJSONValue; const ALine: string; const APosition: TTextPosition;
  const ACaps: TClientCaps);
var
  mItems: TJSONArray;
  mItem: TJSONValue;
  mWordStart, mWordStop: Integer;
  mTyped, mWord: string;
begin
  if ACaps.Legacy or not (AList is TJSONObject) or not (TJSONObject(AList).GetValue('items') is TJSONArray) then
  begin
    Exit;
  end;
  mItems := TJSONArray(TJSONObject(AList).GetValue('items'));
  WordBounds(ALine, APosition.Character, mWordStart, mWordStop);
  mTyped := Copy(ALine, mWordStart + 1, APosition.Character - mWordStart);
  mWord := Copy(ALine, mWordStart + 1, mWordStop - mWordStart);
  for mItem in mItems do
  begin
    if mItem is TJSONObject then
    begin
      if (mTyped <> '') and (FilterStart(TJSONObject(mItem), APosition, mWordStart) = mWordStart) then
      begin
        AlignFilterText(TJSONObject(mItem), mTyped, mWord);
      end;
      AdaptKindAndTags(TJSONObject(mItem), ACaps);
      AdaptEditForClient(TJSONObject(mItem), ALine, APosition, mWordStart, mWordStop, ACaps.CompletionInsertReplace);
      if ACaps.CompletionLabelDetails then
      begin
        AddLabelDetails(TJSONObject(mItem));
      end;
    end;
  end;
end;

end.
