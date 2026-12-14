unit uGoldTypen;

{ Types of the golden corpus. This unit has no cursor markers: the cases in
  the folder cases use it, and the server reads it from disk. }

interface

type
  /// <summary>Colours of the golden corpus.</summary>
  TGoldFarbe = (gfRot, gfGruen, gfBlau);

  TGoldFarben = set of TGoldFarbe;

  /// <summary>A point with a Unicode field name.</summary>
  TGoldPunkt = record
    X: Integer;
    Y: Integer;
    Größe: Double;
    /// <summary>Distance from the origin.</summary>
    function Laenge: Double;
    procedure Verschieben(const ADx, ADy: Integer);
  end;

  /// <summary>An account with a balance.</summary>
  TGoldKonto = class
  private
    FInhaber: string;
    FSaldo: Currency;
  public
    constructor Create(const AInhaber: string);
    /// <summary>Adds an amount to the balance.</summary>
    /// <param name="ABetrag">The amount in euro.</param>
    /// <param name="AText">The booking text.</param>
    procedure Einzahlen(const ABetrag: Currency; const AText: string);
    function Saldo: Currency;
    property Inhaber: string read FInhaber;
  end;

  TGoldSparKonto = class(TGoldKonto)
  public
    Zinssatz: Double;
    procedure Verzinsen;
  end;

const
  GoldStartSaldo = 100;

/// <summary>Sum of two numbers.</summary>
function GoldSumme(const A, B: Integer): Integer; overload;
function GoldSumme(const A, B, C: Integer): Integer; overload;
procedure GoldMelden(const AText: string; AFarbe: TGoldFarbe);

implementation

function TGoldPunkt.Laenge: Double;
begin
  Result := Sqrt(X * X + Y * Y);
end;

procedure TGoldPunkt.Verschieben(const ADx, ADy: Integer);
begin
  Inc(X, ADx);
  Inc(Y, ADy);
end;

constructor TGoldKonto.Create(const AInhaber: string);
begin
  inherited Create;
  FInhaber := AInhaber;
  FSaldo := GoldStartSaldo;
end;

procedure TGoldKonto.Einzahlen(const ABetrag: Currency; const AText: string);
begin
  FSaldo := FSaldo + ABetrag;
end;

function TGoldKonto.Saldo: Currency;
begin
  Result := FSaldo;
end;

procedure TGoldSparKonto.Verzinsen;
begin
  Einzahlen(Saldo * Zinssatz, 'Zins');
end;

function GoldSumme(const A, B: Integer): Integer;
begin
  Result := A + B;
end;

function GoldSumme(const A, B, C: Integer): Integer;
begin
  Result := A + B + C;
end;

procedure GoldMelden(const AText: string; AFarbe: TGoldFarbe);
begin
end;

end.
