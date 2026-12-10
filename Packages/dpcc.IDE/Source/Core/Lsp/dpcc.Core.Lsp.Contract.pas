unit dpcc.Core.Lsp.Contract;

// Werttypen, die der LSP-Client (TLspSession) liefert und die Features darüber verwenden: Probleme
// (Diagnosen, #398), Symbole der projektweiten Suche und Einträge der Typ- und Aufrufhierarchie (#400),
// Treffersicherheit einer Fundstelle (#1119), Ergebnis der Auswirkungsanalyse (#1120) und Bezeichner für
// Werte beim Debuggen (#508).
// Sie liegen im Lsp-Feature, weil die Protokollschicht unten liegt; dpcc.Core.Problems.Contract und
// dpcc.Core.Results.Model führen sie als Alias weiter. Positionen sind 0-basiert in UTF-16-Einheiten.

interface

uses
  System.Generics.Collections,
  System.SysUtils,
  System.JSON;

type

  TDpccSymbol = record
    Name: string;
    /// <summary>Enthaltende Klasse oder Unit (containerName).</summary>
    Container: string;
    /// <summary>LSP SymbolKind.</summary>
    Kind: Integer;
    FileName: string;
    Line: Integer;
    Character: Integer;
  end;

  /// <summary>Treffersicherheit einer Fundstelle (#1119) aus dpccConfidence des Servers.</summary>
  TDpccConfidence = record
    /// <summary>Erschlossen statt sicher: vor dem Umbenennen prüfen.</summary>
    Inferred: Boolean;
    /// <summary>Grund wie im LSP: "interface", "virtual", "ambiguous", "unresolved", "inactiveBranch", "text";
    /// '' bei sicheren Treffern.</summary>
    Reason: string;
    /// <summary>Erklärung des Servers für den Hinweis, etwa „Aufruf über ISpeicherbar.Speichern …“.</summary>
    Explanation: string;
    /// <summary>Aus dem Feld dpccConfidence von AItem; ohne das Feld sicher (ältere Server).</summary>
    class function FromJson(const AItem: TJSONValue): TDpccConfidence; static;
  end;


  TDpccHierarchyItem = record
    Name: string;
    Detail: string;
    /// <summary>LSP SymbolKind.</summary>
    Kind: Integer;
    FileName: string;
    /// <summary>Anfang des Namens (selectionRange), 0-basiert.</summary>
    Line: Integer;
    Character: Integer;
    /// <summary>Der Eintrag als JSON, so wie ihn der Server für Folgeanfragen zurückhaben will.</summary>
    Raw: string;
    /// <summary>Eingehende Aufrufe (#1119): sicher oder erschlossen.</summary>
    Confidence: TDpccConfidence;
    /// <summary>Aufruf über ein Interface bzw. eine virtuelle Methode (#1122): "interface", "virtual" oder ''
    /// (dpccDispatch des Servers).</summary>
    Dispatch: string;
    /// <summary>Umsetzungen, die der Aufruf erreichen kann; 0 ohne Dispatch.</summary>
    Implementations: Integer;
  end;

  /// <summary>Formularbindung einer betroffenen Stelle (#1120): Ereignis-Handler oder Komponentenname.</summary>
  TDpccImpactForm = record
    FileName: string;
    Line: Integer;
    Character: Integer;
    /// <summary>Zeile der Formulardatei, z. B. "OnClick = Button1Click".</summary>
    Text: string;
  end;

  /// <summary>Betroffene Stelle der Auswirkungsanalyse (#1120).</summary>
  TDpccImpactPlace = record
    /// <summary>Die Stelle als Routine, Deklaration oder Unit; Confidence aus dpccConfidence.</summary>
    Item: TDpccHierarchyItem;
    /// <summary>1 = direkt, ab 2 indirekt.</summary>
    Level: Integer;
    /// <summary>"call", "reference", "override", "baseMethod", "interfaceMethod", "implementation".</summary>
    Edge: string;
    /// <summary>Index der verursachenden Stelle in TDpccImpact.Places; -1 = das Symbol.</summary>
    Cause: Integer;
    /// <summary>Erste Verwendung der Ursache in der Stelle (Ziel des Doppelklicks); ohne: die Stelle selbst.</summary>
    UseLine: Integer;
    UseCharacter: Integer;
    /// <summary>Zahl der Verwendungen der Ursache in der Stelle.</summary>
    UseCount: Integer;
    Forms: TArray<TDpccImpactForm>;
    /// <summary>Unit-Ebene (initialization): nicht weiter verfolgt.</summary>
    Terminal: Boolean;
    /// <summary>Name des Tests (Unit.Fixture.Methode), wenn die Stelle einer ist; sonst ''.</summary>
    Test: string;
  end;

  TDpccImpactTest = record
    /// <summary>Unit.Fixture.Methode.</summary>
    Name: string;
    /// <summary>Namen für den Testlauf (--run), bei [TestCase] je Fall.</summary>
    RunNames: TArray<string>;
    FileName: string;
    Line: Integer;
    Level: Integer;
  end;

  /// <summary>Antwort von dpcc/impact (#1120).</summary>
  TDpccImpact = record
    Symbol: TDpccHierarchyItem;
    SymbolForms: TArray<TDpccImpactForm>;
    Depth: Integer;
    Places: TArray<TDpccImpactPlace>;
    Tests: TArray<TDpccImpactTest>;
    /// <summary>Erreichte Grenzen: Tiefe, Anzahl, Zeit.</summary>
    DepthReached: Boolean;
    CountReached: Boolean;
    TimeReached: Boolean;
    /// <summary>Stellen der letzten Ebene, die nicht weiter verfolgt wurden.</summary>
    Unexpanded: Integer;
    MaxPlaces: Integer;
    TimeoutMs: Integer;
    /// <summary>Indizes der Stellen, deren Ursache ACause ist, in Reihenfolge.</summary>
    function Children(ACause: Integer): TArray<Integer>;
    /// <summary>Alle Namen für den Testlauf ohne Doppelte.</summary>
    function RunNames: TArray<string>;
    /// <summary>Gibt es ein Ergebnis (Symbol gefunden)?</summary>
    function Found: Boolean;
  end;

implementation

{ TDpccConfidence }

class function TDpccConfidence.FromJson(const AItem: TJSONValue): TDpccConfidence;
var
  mValue: TJSONValue;
begin
  Result := Default(TDpccConfidence);
  if not (AItem is TJSONObject) then
  begin
    Exit;
  end;
  mValue := TJSONObject(AItem).GetValue('dpccConfidence');
  if not (mValue is TJSONObject) then
  begin
    Exit;
  end;
  Result.Inferred := TJSONObject(mValue).GetValue<string>('level', '') = 'inferred';
  if Result.Inferred then
  begin
    Result.Reason := TJSONObject(mValue).GetValue<string>('reason', '');
    Result.Explanation := TJSONObject(mValue).GetValue<string>('detail', '');
  end;
end;

{ TDpccImpact }

function TDpccImpact.Children(ACause: Integer): TArray<Integer>;
var
  mIndex: Integer;
begin
  Result := nil;
  for mIndex := 0 to High(Places) do
  begin
    if Places[mIndex].Cause = ACause then
    begin
      Result := Result + [mIndex];
    end;
  end;
end;

function TDpccImpact.RunNames: TArray<string>;
var
  mTest: TDpccImpactTest;
  mName, mSeen: string;
begin
  Result := nil;
  mSeen := '|';
  for mTest in Tests do
  begin
    for mName in mTest.RunNames do
    begin
      if Pos('|' + UpperCase(mName) + '|', mSeen) = 0 then
      begin
        mSeen := mSeen + UpperCase(mName) + '|';
        Result := Result + [mName];
      end;
    end;
  end;
end;

function TDpccImpact.Found: Boolean;
begin
  Result := Symbol.Name <> '';
end;

end.
