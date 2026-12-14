unit uCaseHoverDefinition;

interface

implementation

uses
  uGoldTypen;

procedure UseTypes;
var
  K: TGold{|type-name}Konto;
  P: TGoldPunkt;
  S: Currency;
begin
  K := TGoldKonto.Create('A');
  K.Einz{|method-call}ahlen(1, 'B');
  S := K.Sal{|function-call}do + Gold{|const}StartSaldo;
  P.Läng{|no-such-member}e;
  P.Lae{|record-method}nge;
  GoldSu{|overloaded-function}mme(1, 2);
end;

end.
