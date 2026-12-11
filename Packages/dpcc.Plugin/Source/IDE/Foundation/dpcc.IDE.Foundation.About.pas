unit dpcc.IDE.Foundation.About;

// Eintrag von dpcc im Startbildschirm (IOTASplashScreenServices) und im Info-Dialog (IOTAAboutBoxServices) der IDE:
// Name, Version, Beschreibung und das Logo aus branding\dpcc.png. Das Logo liegt als Bitmap in sechs Größen in
// Resources\dpcc.Plugin.Logo.res (24 und 32 nur der Delfin, ab 48 das ganze Bild); über die Überladungen mit
// TGraphicArray (seit Delphi 11) wählt die IDE die Größe passend zur Bildschirmauflösung. Das Pixel unten links hat
// eine sonst nicht benutzte Farbe, falls die IDE es wie beim HBITMAP als Transparenzfarbe nimmt. Die Bitmaps leben
// bis Unregister, weil nicht dokumentiert ist, ob die IDE sie kopiert. Fehlt das Logo, kommt der Eintrag ohne Bild.

interface

type
  TDpccIdeAbout = class
  public
    /// <summary>Startbildschirm und Info-Dialog anmelden; ein fehlender Dienst verhindert den anderen nicht.</summary>
    class procedure Register; static;
    /// <summary>Eintrag im Info-Dialog wieder entfernen (den Startbildschirm gibt es dann nicht mehr).</summary>
    class procedure Unregister; static;
  end;

implementation

{$R '..\..\..\Resources\dpcc.Plugin.Logo.res'}

uses
  Winapi.Windows,
  System.SysUtils,
  Vcl.Graphics,
  ToolsAPI,
  dpcc.Core.Product.Version,
  dpcc.Core.Diagnostics.Guard,
  dpcc.UI.Foundation.Strings;

const
  cNoBitmap = HBITMAP(0);
  cLogoSizes: array[0..5] of Integer = (24, 32, 48, 64, 96, 128);

var
  AboutIndex: Integer = -1;
  SplashDone: Boolean;
  Logo: TGraphicArray;

procedure FreeLogo;
var
  mGraphic: TGraphic;
begin
  for mGraphic in Logo do
  begin
    mGraphic.Free;
  end;
  Logo := nil;
end;

/// <summary>Das Logo in allen Größen, einmal geladen; leer, wenn eine Größe fehlt.</summary>
function LogoImages: TGraphicArray;
var
  mSize: Integer;
  mBitmap: TBitmap;
begin
  if Logo = nil then
  begin
    try
      for mSize in cLogoSizes do
      begin
        mBitmap := TBitmap.Create;
        Logo := Logo + [mBitmap];
        mBitmap.LoadFromResourceName(HInstance, Format('DPCC_LOGO_%d', [mSize]));
        mBitmap.Transparent := False;
      end;
    except
      on E: Exception do
      begin
        FreeLogo;
        TDpccGuard.Report(TDpccFeature.Status, E);
      end;
    end;
  end;
  Result := Logo;
end;

function Title: string;
begin
  Result := TDpccFoundationStrings.Fmt(TDpccFoundationTextId.SymbolTitle, [TDpccPluginVersion.cVersion]);
end;

procedure AddSplash;
begin
  if SplashDone or (SplashScreenServices = nil) then
  begin
    Exit;
  end;
  SplashDone := True;
  if LogoImages <> nil then
  begin
    SplashScreenServices.AddPluginBitmap(Title, LogoImages);
  end
  else
  begin
    SplashScreenServices.AddPluginBitmap(Title, cNoBitmap);
  end;
end;

procedure AddAbout;
var
  mServices: IOTAAboutBoxServices;
begin
  if (AboutIndex >= 0) or not Supports(BorlandIDEServices, IOTAAboutBoxServices, mServices) then
  begin
    Exit;
  end;
  if LogoImages <> nil then
  begin
    AboutIndex := mServices.AddPluginInfo(Title,
      TDpccFoundationStrings.Text(TDpccFoundationTextId.SymbolDescription), LogoImages);
  end
  else
  begin
    AboutIndex := mServices.AddPluginInfo(Title,
      TDpccFoundationStrings.Text(TDpccFoundationTextId.SymbolDescription), cNoBitmap);
  end;
end;

{ TDpccIdeAbout }

class procedure TDpccIdeAbout.Register;
begin
  try
    AddSplash;
  except
    on E: Exception do
      TDpccGuard.Report(TDpccFeature.Status, E);
  end;
  try
    AddAbout;
  except
    on E: Exception do
      TDpccGuard.Report(TDpccFeature.Status, E);
  end;
end;

class procedure TDpccIdeAbout.Unregister;
var
  mAbout: IOTAAboutBoxServices;
begin
  if (AboutIndex >= 0) and Supports(BorlandIDEServices, IOTAAboutBoxServices, mAbout) then
  begin
    mAbout.RemovePluginInfo(AboutIndex);
  end;
  AboutIndex := -1;
  FreeLogo;
end;

end.
