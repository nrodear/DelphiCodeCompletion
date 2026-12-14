unit uCaseUnicode;

{ Lines with ä (one UTF-16 unit, two UTF-8 bytes), € (one UTF-16 unit, three
  UTF-8 bytes) and 𝄞 (two UTF-16 units, four UTF-8 bytes) before the cursor. }

interface

implementation

uses
  uGoldTypen;

procedure Umlaut;
var
  Länge: TGoldPunkt;
begin
  Länge.{|umlaut-dot}
end;

procedure Euro;
var
  P: TGoldPunkt;
begin
  GoldMelden('€€€', gfRot); P.{|euro-dot}
end;

procedure Clef;
var
  P: TGoldPunkt;
begin
  GoldMelden('𝄞𝄞', gfBlau); P.Grö{|clef-prefix}
end;

procedure ClefInsideWord;
var
  P: TGoldPunkt;
begin
  GoldMelden('𝄞', gfBlau); P.Ver{|clef-inside-word}schieben(1, 2);
end;

procedure ClefHover;
begin
  GoldMelden('𝄞', gfRot); GoldSu{|clef-hover}mme(1, 2);
end;

procedure ClefSignature;
begin
  GoldMelden('𝄞 €', gfRot); GoldSumme(1, {|clef-signature}
end;

procedure UnicodeField;
var
  P: TGoldPunkt;
begin
  GoldMelden('𝄞', gfGruen); P.Grö{|unicode-field}ße := 1.5;
end;

{ A postfix template replaces the text from the start of the expression to the
  cursor: the range of its textEdit counts ö in UTF-16. }
procedure UmlautPostfix;
var
  Kontö: TGoldKonto;
begin
  Kontö := TGoldKonto.Create('Ä');
  Kontö.tr{|umlaut-postfix}
end;

{ Read as code points, the cursor would lie 3 columns further right (behind X);
  read as UTF-8 bytes, 9 or 6 columns further. Either gives no hover. }
procedure ClefMember;
var
  P: TGoldPunkt;
begin
  GoldMelden('𝄞𝄞𝄞', gfRot); P.{|clef-member}X := 1;
end;

procedure EuroMember;
var
  P: TGoldPunkt;
begin
  GoldMelden('€€€', gfRot); P.{|euro-member}Y := 2;
end;

end.
