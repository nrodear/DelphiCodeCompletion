unit uCaseMembers;

interface

implementation

uses
  uGoldTypen;

procedure RecordMembers;
var
  P: TGoldPunkt;
begin
  P.{|record-dot}
end;

procedure ClassMembers;
var
  K: TGoldSparKonto;
begin
  K.{|class-dot}
end;

procedure ClassMembersPrefix;
var
  K: TGoldKonto;
begin
  K.Ein{|class-prefix}
end;

procedure InsideWord;
var
  P: TGoldPunkt;
begin
  P.Ver{|inside-word}schieben(1, 2);
end;

procedure EnumExpected;
var
  F: TGoldFarbe;
begin
  F := {|enum-assign}
end;

procedure GlobalPrefix;
begin
  GoldS{|global-prefix}
end;

procedure Postfix;
var
  K: TGoldKonto;
begin
  K := TGoldKonto.Create('A');
  K.tr{|postfix}
end;

end.
