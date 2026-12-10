unit dpcc.Common.Configuration.FieldNameRoutines;

// Eigene Ankerstellen für Feld- und Parameternamen (completion.fieldNameRoutines in settings.json): Hilfsroutinen wie
// GetStr(DS, 'Name') oder DS.Str('Name'), in deren Zeichenkette die Vervollständigung die Namen der Datenmenge aus
// der Formulardatei anbietet wie in FieldByName (#461). Schreibweise wie formatFunctions der Formatroutinen:
//   [{"name": "GetStr", "nameIndex": 1, "dataSetIndex": 0},
//    {"name": "TDataSetHelper.Str", "nameIndex": 0},
//    {"name": "SetParam", "nameIndex": 1, "dataSetIndex": 0, "kind": "param"}]
// - name: Name der Routine; mit Punkt eine Methode. Erkannt wird der Aufruf am letzten Teil des Namens (ohne
//   Namensauflösung, wie Formatroutinen ohne aufgelöstes Symbol).
// - nameIndex: Argument (ab 0) mit der Zeichenkette des Namens; Pflicht.
// - dataSetIndex: Argument (ab 0) mit der Datenmenge; ohne: das Objekt vor dem Punkt (DS in DS.Str('…')).
// - kind: "field" (Vorgabe) oder "param".
// Ungültige Einträge (ohne Namen, ohne bzw. mit falschem Index, unbekannte Art) entfallen still. Vorgabe: leer.
// Der Server liest die Liste über dpcc.Common.Configuration.Internals.EditorOptions, das Plugin für seine Auslöser
// über dpcc.Core.Settings.FieldNameRoutines; beide prüfen jeden Eintrag mit TFieldNameRoutines.TryCreate.

interface

type
  /// <summary>Eine eigene Ankerstelle (completion.fieldNameRoutines).</summary>
  TFieldNameRoutine = record
    /// <summary>Name wie in der Einstellung, z. B. "GetStr" oder "TDataSetHelper.Str".</summary>
    Name: string;
    /// <summary>Argument (ab 0) mit der Zeichenkette des Namens.</summary>
    NameIndex: Integer;
    /// <summary>Argument (ab 0) mit der Datenmenge; -1 (cObjectBeforeDot): das Objekt vor dem Punkt.</summary>
    DataSetIndex: Integer;
    /// <summary>Parameternamen statt Feldnamen (kind "param").</summary>
    Params: Boolean;
    /// <summary>Letzter Teil des Namens ("Str" bei "TDataSetHelper.Str"): Daran wird der Aufruf erkannt.</summary>
    function ShortName: string;
    /// <summary>Die Datenmenge ist das Objekt vor dem Punkt (ohne dataSetIndex).</summary>
    function FromObject: Boolean;
  end;

  TFieldNameRoutines = record
  public const
    /// <summary>dataSetIndex fehlt: die Datenmenge ist das Objekt vor dem Punkt.</summary>
    cObjectBeforeDot = -1;
    /// <summary>Größter Index eines Arguments; darüber gilt der Eintrag als ungültig.</summary>
    cMaxIndex = 15;
    /// <summary>Höchstens so viele Einträge; weitere entfallen.</summary>
    cMaxEntries = 64;
    cKindField = 'field';
    cKindParam = 'param';
    /// <summary>Schlüssel in settings.json unter "completion".</summary>
    cKey = 'fieldNameRoutines';
    cNameKey = 'name';
    cNameIndexKey = 'nameIndex';
    cDataSetIndexKey = 'dataSetIndex';
    cKindKey = 'kind';
  public
    /// <summary>Eintrag aus der Einstellung; False bei ungültigen Werten: Name kein Bezeichner bzw. keine Kette mit
    /// Punkten, ANameIndex außerhalb 0..cMaxIndex, ADataSetIndex weder cObjectBeforeDot noch 0..cMaxIndex oder gleich
    /// ANameIndex, AKind weder '' noch "field" noch "param".</summary>
    class function TryCreate(const AName: string; ANameIndex, ADataSetIndex: Integer; const AKind: string;
      out ARoutine: TFieldNameRoutine): Boolean; static;
  end;

implementation

uses
  System.SysUtils,
  System.RegularExpressions;

{ TFieldNameRoutine }

function TFieldNameRoutine.ShortName: string;
begin
  Result := Copy(Name, LastDelimiter('.', Name) + 1, MaxInt);
end;

function TFieldNameRoutine.FromObject: Boolean;
begin
  Result := DataSetIndex < 0;
end;

{ TFieldNameRoutines }

class function TFieldNameRoutines.TryCreate(const AName: string; ANameIndex, ADataSetIndex: Integer;
  const AKind: string; out ARoutine: TFieldNameRoutine): Boolean;
var
  mName: string;
begin
  ARoutine := Default(TFieldNameRoutine);
  mName := Trim(AName);
  Result := TRegEx.IsMatch(mName, '^[A-Za-z_]\w*(\.[A-Za-z_]\w*)*$') and (ANameIndex >= 0) and
    (ANameIndex <= cMaxIndex) and ((ADataSetIndex = cObjectBeforeDot) or ((ADataSetIndex >= 0) and
    (ADataSetIndex <= cMaxIndex) and (ADataSetIndex <> ANameIndex))) and
    ((AKind = '') or SameText(AKind, cKindField) or SameText(AKind, cKindParam));
  if Result then
  begin
    ARoutine.Name := mName;
    ARoutine.NameIndex := ANameIndex;
    ARoutine.DataSetIndex := ADataSetIndex;
    ARoutine.Params := SameText(AKind, cKindParam);
  end;
end;

end.
