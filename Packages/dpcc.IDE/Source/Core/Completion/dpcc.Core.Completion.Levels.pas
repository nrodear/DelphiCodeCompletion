unit dpcc.Core.Completion.Levels;

// Gestufte Liste (K5), ohne Fenster und ohne IDE: Das erste Strg+Leertaste zeigt die übliche Liste (Stufe Usual).
// Ein weiteres Strg+Leertaste an derselben Stelle, solange die Liste von dpcc offen ist, schaltet die Stufe um:
//   - Usual -> More: dazu nicht sichtbare Mitglieder (markiert, am Ende), Symbole aller Units des Index ohne
//     Mindestlänge des Anfangs und eine großzügigere Grenze.
//   - More -> Usual: Der dritte Druck kehrt zur üblichen Liste zurück; so geht es ohne Schließen zurück, und jeder
//     weitere Druck bewirkt etwas (Stehenbleiben hieße nur eine überflüssige Anfrage).
// „Dieselbe Stelle“ ist die Stelle, an der die offene Liste steht (Datei, Zeile, Zeichen, Text der Zeile): Follow
// meldet sie beim Öffnen und bei jedem Mitfiltern nach einer Eingabe. Damit gilt der Wechsel auch für eine Liste, die
// nach "." oder beim Tippen aufging, wie es ihre Fußzeile verspricht. Eine andere Stelle oder eine geschlossene Liste
// beginnt wieder mit Usual.
// Stepped sagt dem Aufrufer, dass die offene Liste stehen bleibt und nur ihre Stufe wechselt
// (TDpccCompletionController.ChangeLevel statt Start, kein Flackern).
// Der Merker für die Liste der IDE (TDpccCompletionFallback, L3) hat Vorrang: Gehört die Taste der IDE, fragt der
// Aufrufer Press gar nicht erst.

interface

{$SCOPEDENUMS ON}

uses
  dpcc.Core.Completion.Contract,
  dpcc.Core.Completion.Fallback;

type
  /// <summary>Merker für die Stufe der Liste beim wiederholten Strg+Leertaste (K5); nur im Hauptthread.</summary>
  TDpccListLevels = class
  private
    FPlace: TDpccCompletionPlace;
    FKnown: Boolean;
    FStepped: Boolean;
  public
    /// <summary>Die offene Liste steht jetzt an APlace (geöffnet oder nach einer Eingabe mitgefiltert).</summary>
    procedure Follow(const APlace: TDpccCompletionPlace);
    /// <summary>Strg+Leertaste über die Taste von dpcc an APlace. AListOpen: Die Liste von dpcc ist offen (auch
    /// während sie lädt oder leer ist), AOpenLevel ihre Stufe; AEnabled: Einstellung ListLevels. Liefert
    /// die Stufe der Anfrage: die andere Stufe, wenn alles zutrifft und die offene Liste an genau dieser Stelle steht
    /// (Stepped True), sonst Usual (Stepped False). Merkt sich APlace wie Follow.</summary>
    function Press(const APlace: TDpccCompletionPlace; AListOpen: Boolean; AOpenLevel: TDpccListLevel;
      AEnabled: Boolean): TDpccListLevel;
    /// <summary>Merker verwerfen (anderer Reiter, Hauptschalter aus).</summary>
    procedure Reset;
    /// <summary>Der letzte Press hat die Stufe der offenen Liste gewechselt: Die Liste bleibt stehen, bis die
    /// Antwort da ist.</summary>
    property Stepped: Boolean read FStepped;
    /// <summary>Gemerkte Stelle; nur nach Follow bzw. Press belegt.</summary>
    property Place: TDpccCompletionPlace read FPlace;
  end;

{$SCOPEDENUMS OFF}

implementation

{ TDpccListLevels }

procedure TDpccListLevels.Follow(const APlace: TDpccCompletionPlace);
begin
  FPlace := APlace;
  FKnown := True;
end;

function TDpccListLevels.Press(const APlace: TDpccCompletionPlace; AListOpen: Boolean; AOpenLevel: TDpccListLevel;
  AEnabled: Boolean): TDpccListLevel;
begin
  FStepped := AEnabled and AListOpen and FKnown and FPlace.Same(APlace);
  if not FStepped then
  begin
    Result := TDpccListLevel.Usual;
  end
  else if AOpenLevel = TDpccListLevel.Usual then
  begin
    Result := TDpccListLevel.More;
  end
  else
  begin
    Result := TDpccListLevel.Usual;
  end;
  Follow(APlace);
end;

procedure TDpccListLevels.Reset;
begin
  FPlace := Default(TDpccCompletionPlace);
  FKnown := False;
  FStepped := False;
end;

end.
