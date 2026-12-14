unit uCaseSignatures;

interface

implementation

uses
  uGoldTypen;

procedure Overloads;
begin
  GoldSumme({|overload-open}
end;

procedure SecondArgument;
begin
  GoldSumme(1, {|overload-second}
end;

procedure MethodCall;
var
  K: TGoldKonto;
begin
  K.Einzahlen(10, {|method-second}
end;

procedure EnumArgument;
begin
  GoldMelden('Text', {|enum-argument}
end;

end.
