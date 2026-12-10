unit dpcc.Core.Completion.KindFilter;

// Art-Filter in der offenen Liste (AF), ohne Fenster und ohne IDE: Ein Tastenkürzel schaltet die offene Liste reihum
// auf eine Gruppe von Arten, wie die Filter der Vervollständigung in anderen Editoren:
//   Alle -> Methoden -> Eigenschaften -> Felder, Variablen, Konstanten -> Typen -> Alle (rückwärts umgekehrt).
// Gruppen nach den Arten der Einträge (TDpccItemKind, wie TDpccItemPresentation.KindWord sie als Wort zeigt):
//   - Methoden: function, procedure, constructor, destructor (Method, Function_, Procedure_, Constructor_,
//     Destructor_).
//   - Eigenschaften: property, event (Property_, Event).
//   - Felder, Variablen, Konstanten: field, var, const (Field, Variable, Parameter, Constant, EnumMember).
//   - Typen: type (Type_, Class_, Interface_, Record_, Enum) und Attribute nach "[" (#465).
//   - Zu keiner Gruppe, also nur unter „Alle“: Schlüsselwörter, Units, XMLDoc-Tags, Vorlagen (Snippet, Code-Vorlagen
//     der IDE, Einträge mit Platzhaltern, Postfix, Gerüste anonymer Methoden), Anlege-Einträge („Neue Methode …“,
//     Deklarationen eines unbekannten Namens), Hinweise, „Alle Werte einfügen“, „Freigabe absichern“ und die Zeilen
//     von „Alle Felder zuweisen“.
// Regeln:
//   - Eine Gruppe ohne Treffer wird beim Weiterschalten übersprungen; „Alle“ nie. Treffer sind die Einträge vor dem
//     gedämpften Rest (#497); Überschriften zählen nicht.
//   - Getipptes filtert weiter wie bisher; der Art-Filter wirkt danach auf die gefundene Reihenfolge. Hat die gewählte
//     Gruppe für das Getippte keinen Treffer, zeigt die Liste alle Treffer (gezeigte Gruppe „Alle“); die Wahl bleibt
//     und gilt wieder, sobald die Gruppe Treffer hat.
//   - Überschriften bleiben nur, wenn unter ihnen noch ein Eintrag steht; die Stelle des Rests (#497) rückt mit.
// Wer die Gruppe hält und wann sie zurückfällt (Schließen, neue Liste), regelt TDpccCompletionController; die Tasten
// das Plugin (dpcc.IDE.Completion.Editor), die Fußzeile dpcc.UI.Completion.PopupTexts.

interface

uses
  dpcc.Core.Completion.Contract;

{$SCOPEDENUMS ON}

type
  /// <summary>Gruppe des Art-Filters (AF); All = kein Filter.</summary>
  TDpccKindGroup = (All, Methods, Properties, Variables, Types);

  /// <summary>Gezeigte bzw. gefundene Liste: Einträge, Reihenfolge (Überschriften negativ, TDpccRanking) und Position
  /// des ersten Eintrags ohne Treffer (#497, -1 ohne).</summary>
  TDpccKindList = record
    Items: TDpccCompletionItems;
    Order: TArray<Integer>;
    RestStart: Integer;
    class function Make(const AItems: TDpccCompletionItems; const AOrder: TArray<Integer>;
      ARestStart: Integer): TDpccKindList; static;
  end;

  /// <summary>Ansicht, die den aktiven Art-Filter zeigt (Fußzeile des Popups); wahlweise neben
  /// IDpccCompletionView.</summary>
  IDpccCompletionKindView = interface
    ['{5B0E7C23-8F4A-4D61-9E3B-2A7C6D1F8E49}']
    /// <summary>Gezeigte Gruppe der folgenden Liste; All = kein Filter, keine Zeile.</summary>
    procedure ShowKindGroup(AGroup: TDpccKindGroup);
  end;

  /// <summary>Regeln des Art-Filters als reine Funktionen.</summary>
  TDpccKindFilter = class
  public
    /// <summary>Gruppe eines Eintrags; All, wenn er zu keiner Gruppe gehört (nur unter „Alle“ zu sehen).</summary>
    class function GroupOf(const AItem: TDpccCompletionItem): TDpccKindGroup; static;
    /// <summary>Gehört AItem zu AGroup? Unter All jeder Eintrag.</summary>
    class function InGroup(const AItem: TDpccCompletionItem; AGroup: TDpccKindGroup): Boolean; static;
    /// <summary>Treffer von AGroup in AList: Einträge vor dem Rest, ohne Überschriften.</summary>
    class function Count(const AList: TDpccKindList; AGroup: TDpccKindGroup): Integer; static;
    /// <summary>Nächste Gruppe nach ACurrent (AForward) bzw. davor, Gruppen ohne Treffer in AList übersprungen;
    /// All, wenn keine andere Gruppe Treffer hat.</summary>
    class function Next(const AList: TDpccKindList; ACurrent: TDpccKindGroup;
      AForward: Boolean): TDpccKindGroup; static;
    /// <summary>Gruppe, die für AList gezeigt wird: AGroup, wenn sie Treffer hat, sonst All.</summary>
    class function Effective(const AList: TDpccKindList; AGroup: TDpccKindGroup): TDpccKindGroup; static;
    /// <summary>AList gefiltert auf AGroup (über Effective; AShown ist die gezeigte Gruppe): nur ihre Einträge in
    /// derselben Reihenfolge, Überschriften nur über verbliebenen Einträgen, RestStart nachgeführt. Mit AShown All
    /// unverändert.</summary>
    class function Apply(const AList: TDpccKindList; AGroup: TDpccKindGroup;
      out AShown: TDpccKindGroup): TDpccKindList; static;
  end;

{$SCOPEDENUMS OFF}

implementation

uses
  dpcc.Core.Completion.Ranking;

{ TDpccKindList }

class function TDpccKindList.Make(const AItems: TDpccCompletionItems; const AOrder: TArray<Integer>;
  ARestStart: Integer): TDpccKindList;
begin
  Result.Items := AItems;
  Result.Order := AOrder;
  Result.RestStart := ARestStart;
end;

{ TDpccKindFilter }

class function TDpccKindFilter.GroupOf(const AItem: TDpccCompletionItem): TDpccKindGroup;
begin
  Result := TDpccKindGroup.All;
  // Vorlagen, Anlege-Einträge, Hinweise und Angebote gehören zu keiner Gruppe, gleich welche Art sie melden.
  if AItem.IsAction or AItem.Postfix or AItem.Hint or AItem.Pinned or AItem.Guard or AItem.Assign or
    (AItem.Unknown <> '') or (AItem.CodeTemplate <> '') or (AItem.PlaceholderText <> '') or
    (AItem.MethodRef <> '') then
  begin
    Exit;
  end;
  // Attribute nach "[" (#465) zeigt die Liste als type.
  if AItem.Attribute then
  begin
    Exit(TDpccKindGroup.Types);
  end;
  case AItem.Kind of
    TDpccItemKind.Method, TDpccItemKind.Function_, TDpccItemKind.Procedure_, TDpccItemKind.Constructor_,
    TDpccItemKind.Destructor_:
      Result := TDpccKindGroup.Methods;
    TDpccItemKind.Property_, TDpccItemKind.Event:
      Result := TDpccKindGroup.Properties;
    TDpccItemKind.Field, TDpccItemKind.Variable, TDpccItemKind.Parameter, TDpccItemKind.Constant,
    TDpccItemKind.EnumMember:
      Result := TDpccKindGroup.Variables;
    TDpccItemKind.Type_, TDpccItemKind.Class_, TDpccItemKind.Interface_, TDpccItemKind.Record_,
    TDpccItemKind.Enum:
      Result := TDpccKindGroup.Types;
  else
    // Unknown, Unit_, Keyword, Snippet, XmlDocTag: nur unter „Alle“.
    Result := TDpccKindGroup.All;
  end;
end;

class function TDpccKindFilter.InGroup(const AItem: TDpccCompletionItem; AGroup: TDpccKindGroup): Boolean;
begin
  Result := (AGroup = TDpccKindGroup.All) or (GroupOf(AItem) = AGroup);
end;

class function TDpccKindFilter.Count(const AList: TDpccKindList; AGroup: TDpccKindGroup): Integer;
var
  mPosition: Integer;
begin
  Result := 0;
  for mPosition := 0 to High(AList.Order) do
  begin
    if (AList.RestStart >= 0) and (mPosition >= AList.RestStart) then
    begin
      Break;
    end;
    if not TDpccRanking.IsHeader(AList.Order[mPosition]) and InGroup(AList.Items[AList.Order[mPosition]], AGroup) then
    begin
      Inc(Result);
    end;
  end;
end;

class function TDpccKindFilter.Next(const AList: TDpccKindList; ACurrent: TDpccKindGroup;
  AForward: Boolean): TDpccKindGroup;
var
  mStep: Integer;
  mOrdinal: Integer;
begin
  mOrdinal := Ord(ACurrent);
  for mStep := 1 to Ord(High(TDpccKindGroup)) + 1 do
  begin
    if AForward then
    begin
      mOrdinal := (mOrdinal + 1) mod (Ord(High(TDpccKindGroup)) + 1);
    end
    else
    begin
      mOrdinal := (mOrdinal + Ord(High(TDpccKindGroup))) mod (Ord(High(TDpccKindGroup)) + 1);
    end;
    Result := TDpccKindGroup(mOrdinal);
    // „Alle“ wird nie übersprungen; die übrigen nur mit Treffern.
    if (Result = TDpccKindGroup.All) or (Count(AList, Result) > 0) then
    begin
      Exit;
    end;
  end;
  Result := TDpccKindGroup.All;
end;

class function TDpccKindFilter.Effective(const AList: TDpccKindList; AGroup: TDpccKindGroup): TDpccKindGroup;
begin
  Result := AGroup;
  if (AGroup <> TDpccKindGroup.All) and (Count(AList, AGroup) = 0) then
  begin
    Result := TDpccKindGroup.All;
  end;
end;

class function TDpccKindFilter.Apply(const AList: TDpccKindList; AGroup: TDpccKindGroup;
  out AShown: TDpccKindGroup): TDpccKindList;
var
  mPosition, mValue: Integer;
  mPending: TArray<Integer>;
  mAfterItem: Boolean;
begin
  AShown := Effective(AList, AGroup);
  if AShown = TDpccKindGroup.All then
  begin
    Exit(AList);
  end;
  Result := TDpccKindList.Make(AList.Items, nil, -1);
  mPending := nil;
  mAfterItem := False;
  for mPosition := 0 to High(AList.Order) do
  begin
    mValue := AList.Order[mPosition];
    if TDpccRanking.IsHeader(mValue) then
    begin
      // Eine Überschrift nach einem Eintrag beginnt eine neue Gruppe; die vorige ohne Eintrag entfällt.
      if mAfterItem then
      begin
        mPending := nil;
      end;
      mPending := mPending + [mValue];
      mAfterItem := False;
      Continue;
    end;
    mAfterItem := True;
    if not InGroup(AList.Items[mValue], AShown) then
    begin
      Continue;
    end;
    Result.Order := Result.Order + mPending;
    mPending := nil;
    if (AList.RestStart >= 0) and (mPosition >= AList.RestStart) and (Result.RestStart < 0) then
    begin
      Result.RestStart := Length(Result.Order);
    end;
    Result.Order := Result.Order + [mValue];
  end;
end;

end.
