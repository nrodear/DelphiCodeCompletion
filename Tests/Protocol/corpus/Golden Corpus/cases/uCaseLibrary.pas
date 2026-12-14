unit uCaseLibrary;

{ Cases against the installed Delphi library: only "contains" checks, because
  the lists depend on the Delphi version. }

interface

implementation

uses
  System.SysUtils, System.Classes;

procedure StringListMembers;
var
  L: TStringList;
begin
  L.{|stringlist-dot}
end;

procedure IntToStrSignature;
begin
  IntToStr({|inttostr-open}
end;

procedure LibraryHover;
var
  S: string;
begin
  S := IntTo{|inttostr-name}Str(1);
  S := UpperCase(S);
end;

end.
