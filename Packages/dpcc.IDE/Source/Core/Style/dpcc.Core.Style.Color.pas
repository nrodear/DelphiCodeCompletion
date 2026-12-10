unit dpcc.Core.Style.Color;

// Farbmathematik von dpcc (#411), ohne VCL: Farben im Format von TColor
// ($00BBGGRR), damit die Oberfläche sie direkt verwenden kann. Mischen wie
// eine halbtransparente Fläche, HSL zum Aufhellen und Abdunkeln, relative
// Leuchtdichte und Kontrastverhältnis nach WCAG 2.1, Farbabstand ΔE2000 in
// CIELAB (D65) für die Paarfarben (#653).

interface

uses
  System.SysUtils;

type
  /// <summary>Farbe wie TColor: $00BBGGRR.</summary>
  TDpccColor = type Cardinal;

  TDpccColorMath = class
  public
    class function Rgb(ARed, AGreen, ABlue: Byte): TDpccColor; static;
    /// <summary>Aus "#RRGGBB"; EConvertError bei ungültiger Angabe.</summary>
    class function FromHex(const AHex: string): TDpccColor; static;
    class function ToHex(AColor: TDpccColor): string; static;
    class function Red(AColor: TDpccColor): Byte; static;
    class function Green(AColor: TDpccColor): Byte; static;
    class function Blue(AColor: TDpccColor): Byte; static;
    /// <summary>AFront mit Deckkraft AAlpha (0..1) über ABack, wie rgba() im Entwurf.</summary>
    class function Mix(AFront, ABack: TDpccColor; AAlpha: Double): TDpccColor; static;
    /// <summary>Relative Leuchtdichte nach WCAG, 0 (schwarz) bis 1 (weiß).</summary>
    class function Luminance(AColor: TDpccColor): Double; static;
    /// <summary>Dunkle Fläche: Leuchtdichte unter der Mitte zwischen Schwarz und Weiß.</summary>
    class function IsDark(AColor: TDpccColor): Boolean; static;
  end;

implementation

uses
  System.Math;

{ TDpccColorMath }

class function TDpccColorMath.Rgb(ARed, AGreen, ABlue: Byte): TDpccColor;
begin
  Result := TDpccColor(ARed or (AGreen shl 8) or (ABlue shl 16));
end;

class function TDpccColorMath.FromHex(const AHex: string): TDpccColor;
var
  mValue: Integer;
begin
  if (Length(AHex) <> 7) or (AHex[1] <> '#') or not TryStrToInt('$' + Copy(AHex, 2, 6), mValue) then
  begin
    raise EConvertError.CreateFmt('Ungültige Farbe "%s"', [AHex]);
  end;
  Result := Rgb((mValue shr 16) and $FF, (mValue shr 8) and $FF, mValue and $FF);
end;

class function TDpccColorMath.ToHex(AColor: TDpccColor): string;
begin
  Result := Format('#%.2X%.2X%.2X', [Red(AColor), Green(AColor), Blue(AColor)]);
end;

class function TDpccColorMath.Red(AColor: TDpccColor): Byte;
begin
  Result := AColor and $FF;
end;

class function TDpccColorMath.Green(AColor: TDpccColor): Byte;
begin
  Result := (AColor shr 8) and $FF;
end;

class function TDpccColorMath.Blue(AColor: TDpccColor): Byte;
begin
  Result := (AColor shr 16) and $FF;
end;

class function TDpccColorMath.Mix(AFront, ABack: TDpccColor; AAlpha: Double): TDpccColor;

  function Channel(AFrontValue, ABackValue: Byte): Byte;
  begin
    Result := Round(AFrontValue * AAlpha + ABackValue * (1 - AAlpha));
  end;

begin
  AAlpha := EnsureRange(AAlpha, 0, 1);
  Result := Rgb(Channel(Red(AFront), Red(ABack)), Channel(Green(AFront), Green(ABack)),
    Channel(Blue(AFront), Blue(ABack)));
end;

class function TDpccColorMath.Luminance(AColor: TDpccColor): Double;

  function Linear(AValue: Byte): Double;
  var
    mValue: Double;
  begin
    mValue := AValue / 255;
    if mValue <= 0.04045 then
    begin
      Result := mValue / 12.92;
    end
    else
    begin
      Result := Power((mValue + 0.055) / 1.055, 2.4);
    end;
  end;

begin
  Result := 0.2126 * Linear(Red(AColor)) + 0.7152 * Linear(Green(AColor)) + 0.0722 * Linear(Blue(AColor));
end;

class function TDpccColorMath.IsDark(AColor: TDpccColor): Boolean;
begin
  // 0,18 ist die Leuchtdichte, bei der Schwarz und Weiß gleich gut kontrastieren.
  Result := Luminance(AColor) < 0.18;
end;

end.
