unit uCaseLocals;

{ Hover and definition of local variables. The definition lands on the
  declaration in this file, so the start column of the answer counts the
  characters before it in UTF-16: 𝄞 two units, ä and € one each.
  This unit has no incomplete statements (see test_protocol.py,
  test_incomplete_dot_does_not_disturb_later_routines). }

interface

implementation

uses
  uGoldTypen;

procedure LocalDefinitions;
var
  {𝄞} Lokal: TGoldPunkt; {ä€} Zweite: TGoldPunkt;
begin
  Lok{|local-clef}al.X := 1;
  Zwei{|local-euro}te.Y := 2;
end;

procedure LocalDefinitionsPlain;
var
  Erste: TGoldKonto;
  Andere: TGoldKonto;
begin
  Ers{|plain-local-first}te := TGoldKonto.Create('A');
  Andere := Erste;
  Ande{|plain-local-second}re.Einzahlen(1, 'B');
end;

end.
