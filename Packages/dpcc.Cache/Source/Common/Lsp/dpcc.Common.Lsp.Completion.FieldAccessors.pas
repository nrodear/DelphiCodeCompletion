unit dpcc.Common.Lsp.Completion.FieldAccessors;

// As…-Eigenschaft zur Feldart hinter FieldByName('Preis'). (ebenso FindField, Fields.FieldByName und
// ParamByName): Die Liste der Mitglieder von TField bzw. TParam bekommt die Eigenschaft, die zur Feldart des Namens
// passt, vorn bzw. direkt hinter die Einträge des erwarteten Typs.
// - Feldart: Klasse des persistenten Feldes in der Formulardatei (TCurrencyField → AsCurrency), bei Parametern
//   DataType der Params-Sammlung (ftInteger → AsInteger); Tabelle in TDataFieldKind. Gelesen über
//   TDataFieldNames.Lookup wie die Namen im Literal (#461), also aus derselben Quelle; eine weitere Quelle
//   (Spaltentypen aus Schema-Dateien) füllt dort TDataName.FieldKind.
// - Nur ein einzelnes String-Literal; der Name gilt ohne Groß-/Kleinschreibung. Variable, Konstante, zusammengesetzte
//   Ausdrücke und unbekannte Feldarten (Spalte nur aus der SQL-Anweisung, zur Laufzeit erzeugte Datenmenge) lassen
//   die Liste, wie sie ist.
// - Nur Eigenschaften, die in der Liste stehen; fehlt die beste (AsSingle), gilt der Ersatz der Tabelle (AsFloat).
// - Ohne passenden Eintrag des erwarteten Typs: vorn und vorgewählt (preselect). Mit erwartetem Typ bleibt dessen
//   Gruppe vorn; passt die Eigenschaft selbst, steht sie an deren Anfang, sonst direkt dahinter, nicht vorgewählt.
//   Ihre Umwandlung in den erwarteten Typ (#490, direkt vor ihr) zieht mit.
// - Hinweis im Detail: "Feld Preis: TCurrencyField" bzw. "Parameter Id: ftInteger"; data.fieldKind für das Plugin.
// Für Plugin und dpcc.LspServer.exe dieselbe Liste.

interface

{$SCOPEDENUMS ON}

uses
  dpcc.Common.Editing.DataFieldNames,
  dpcc.Common.Lsp.CompletionRequest;

type
  TCompletionFieldAccessors = class
  public
    /// <summary>Steht der Cursor hinter FieldByName('Preis'). und Verwandten, deren Name eine bekannte Feldart hat?
    /// ACall: der Aufruf, AKind: die Feldart (aus der Formulardatei über ARequest.ReadText). False ohne ReadText,
    /// ohne Datenmenge in der Formulardatei und bei unbekannter Feldart.</summary>
    class function KindAt(ARequest: TCompletionRequest; out ACall: TDataNameCall; out AKind: TDataFieldKind): Boolean;
      static;
    /// <summary>AItems mit der As…-Eigenschaft zu AKind (die erste der Tabelle, die in AItems steht) vorn und
    /// vorgewählt bzw., wenn Einträge zum erwarteten Typ passen (Fits), am Anfang dieser Gruppe (passt sie selbst)
    /// oder direkt dahinter, ihre Umwandlungen (#490) mit ihr; Detail "Feld AName: Herkunft" bzw.
    /// "Parameter AName: Herkunft", FieldKind gesetzt. Unverändert ohne solche Eigenschaft.</summary>
    class function Apply(const AItems: TArray<TCompletionItem>; ANameKind: TDataNameKind; const AName: string;
      const AKind: TDataFieldKind): TArray<TCompletionItem>; static;
    /// <summary>KindAt und Apply für die allgemeine Liste an der Stelle von ARequest; sonst AItems unverändert.
    /// </summary>
    class function Order(ARequest: TCompletionRequest; const AItems: TArray<TCompletionItem>): TArray<TCompletionItem>;
      static;
  end;

implementation

uses
  System.SysUtils,
  dpcc.Common.Lsp.CompletionCollector;

const
  /// <summary>Wort für den Hinweis im Detail.</summary>
  cKindWords: array[TDataNameKind] of string = ('Feld', 'Parameter', 'Komponente');

/// <summary>Stelle der Eigenschaft AName in AItems (ohne Groß-/Kleinschreibung): ein gewöhnliches Mitglied, keine
/// Umwandlung, Kette, Aktion, Variante oder nicht sichtbares bzw. nicht verfügbares Mitglied; -1 ohne.</summary>
function PropertyIndex(const AItems: TArray<TCompletionItem>; const AName: string): Integer;
var
  mIndex: Integer;
begin
  for mIndex := 0 to High(AItems) do
  begin
    if (AItems[mIndex].Kind = cKindProperty) and SameText(AItems[mIndex].Name, AName) and
      (AItems[mIndex].Conversion = '') and not AItems[mIndex].Chain and (AItems[mIndex].Action = '') and
      (AItems[mIndex].SameNameOf = '') and (AItems[mIndex].Hidden = '') and not AItems[mIndex].Unavailable then
    begin
      Exit(mIndex);
    end;
  end;
  Result := -1;
end;

/// <summary>Stelle des ersten bzw. (ALast) letzten Eintrags mit Fits; -1 ohne.</summary>
function FittingIndex(const AItems: TArray<TCompletionItem>; ALast: Boolean): Integer;
var
  mIndex: Integer;
begin
  Result := -1;
  for mIndex := 0 to High(AItems) do
  begin
    if AItems[mIndex].Fits then
    begin
      Result := mIndex;
      if not ALast then
      begin
        Exit;
      end;
    end;
  end;
end;

{ TCompletionFieldAccessors }

class function TCompletionFieldAccessors.KindAt(ARequest: TCompletionRequest; out ACall: TDataNameCall;
  out AKind: TDataFieldKind): Boolean;
var
  mLines: TArray<string>;
  mNames: TArray<TDataName>;
  mSql: string;
  mFound: Boolean;
  mSource: TDataLookupSource;
begin
  ACall := Default(TDataNameCall);
  AKind := Default(TDataFieldKind);
  mLines := ARequest.Lines;
  // Auch ohne Datenmenge davor im Rumpf von "with Q do".
  if (ARequest.Position.Line < 0) or (ARequest.Position.Line > High(mLines)) or
    not (TDataFieldNames.WithMemberCallAt(mLines[ARequest.Position.Line], ARequest.Position.Character,
    ARequest.Text, ARequest.Position.Line, ACall) or
    TDataFieldNames.MemberCallAt(mLines[ARequest.Position.Line], ARequest.Position.Character, ACall)) or
    not Assigned(ARequest.ReadText) then
  begin
    Exit(False);
  end;
  // Dieselbe Quelle wie die Namen im Literal (Formulardatei, SQL im Quelltext der Routine, Schema bei "select *"),
  // nichts Geratenes.
  mSource := TDataLookupSource.Create(ARequest.Text, ARequest.FileName, ARequest.Index,
    function(const AName: string; out AContent: string): Boolean
    begin
      Result := ARequest.ReadText(AName, AContent);
    end).WithCursor(ARequest.Position.Line, ARequest.Position.Character);
  mSource.SchemaFor := ARequest.SqlSchemaFor;
  mNames := TDataFieldNames.Lookup(mSource, ACall, mSql, mFound);
  Result := mFound and TDataFieldNames.FieldKindOf(mNames, ACall.Content, AKind);
end;

class function TCompletionFieldAccessors.Apply(const AItems: TArray<TCompletionItem>; ANameKind: TDataNameKind;
  const AName: string; const AKind: TDataFieldKind): TArray<TCompletionItem>;
var
  mAccessor: string;
  mFound, mStart, mTarget, mIndex: Integer;
  mBlock: TArray<TCompletionItem>;
begin
  Result := AItems;
  mFound := -1;
  for mAccessor in AKind.Accessors(ANameKind) do
  begin
    mFound := PropertyIndex(AItems, mAccessor);
    if mFound >= 0 then
    begin
      Break;
    end;
  end;
  if mFound < 0 then
  begin
    Exit;
  end;
  // Umwandlungen der Eigenschaft (#490) stehen direkt vor ihr und ziehen mit.
  mStart := mFound;
  while (mStart > 0) and (AItems[mStart - 1].Conversion <> '') and
    SameText(AItems[mStart - 1].ConvertFrom, AItems[mFound].Name) do
  begin
    Dec(mStart);
  end;
  mBlock := Copy(AItems, mStart, mFound - mStart + 1);
  Result := Copy(AItems);
  Delete(Result, mStart, Length(mBlock));
  mBlock[High(mBlock)].Detail := Format('%s %s: %s', [cKindWords[ANameKind], AName, AKind.Origin]);
  mBlock[High(mBlock)].FieldKind := AKind.Origin;
  // Ohne passenden Eintrag gilt kein erwarteter Typ: vorn und vorgewählt. Sonst bleibt die Gruppe des erwarteten
  // Typs vorn; die Vorwahl unterbleibt, weil das Plugin vorgewählte Einträge vor diese Gruppe stellt.
  mTarget := FittingIndex(Result, False);
  if mTarget < 0 then
  begin
    mTarget := 0;
    mBlock[High(mBlock)].Preselect := True;
  end
  else if not mBlock[High(mBlock)].Fits then
  begin
    mTarget := FittingIndex(Result, True) + 1;
  end;
  for mIndex := High(mBlock) downto 0 do
  begin
    Insert(mBlock[mIndex], Result, mTarget);
  end;
end;

class function TCompletionFieldAccessors.Order(ARequest: TCompletionRequest;
  const AItems: TArray<TCompletionItem>): TArray<TCompletionItem>;
var
  mCall: TDataNameCall;
  mKind: TDataFieldKind;
begin
  Result := AItems;
  if (Length(AItems) > 0) and KindAt(ARequest, mCall, mKind) then
  begin
    Result := Apply(AItems, mCall.Kind, mCall.Content, mKind);
  end;
end;

end.
