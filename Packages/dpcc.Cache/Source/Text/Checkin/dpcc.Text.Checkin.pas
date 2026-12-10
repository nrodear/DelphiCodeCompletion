unit dpcc.Text.Checkin;

// Was in eine eingecheckte Einstellungsdatei darf, gemeinsam für Server und
// Plugin (#486): dpcc.json und die Projektdatei .dpcc liegen im
// Repository und gelten für alle im Team. Zugangsdaten (Passwort, Token,
// Benutzer …) und absolute Pfade gehören nicht hinein; Server und Plugin
// ignorieren solche Einträge beim Lesen und melden sie. Für .dpcc gilt
// zusätzlich: kein relativer Pfad, der aus dem Projekt herausführt.
// Pfade wie unter Windows: „\“ und „/“ trennen, Groß-/Kleinschreibung egal.

interface

type
  TTextCheckin = class
  public
    /// <summary>Schlüssel, unter dem Zugangsdaten stehen (password, token, apiKey, secret, user, login …); ohne
    /// Rücksicht auf Groß-/Kleinschreibung, „-“, „_“, „.“ und Leerzeichen. Nur der ganze Name zählt:
    /// "tokenCount" oder die Regel "hardcoded-password" sind keine Zugangsdaten.</summary>
    class function IsCredentialKey(const AKey: string): Boolean; static;
    /// <summary>Adresse mit Zugangsdaten: Benutzer oder Passwort vor „@“ (https://user:pw@host/…) oder ein
    /// Abfrageparameter wie ?token=… bzw. &amp;api_key=… (Namen wie bei IsCredentialKey).</summary>
    class function HasUrlCredentials(const AValue: string): Boolean; static;
    /// <summary>Laufwerk („C:\“, „C:/“, „C:“) oder UNC-Pfad („\\server“, „//server“): ein Ort auf genau einem
    /// Rechner. Glob-Muster wie "/Generated/**" zählen nicht.</summary>
    class function IsMachinePath(const APath: string): Boolean; static;
  end;

implementation

uses
  System.SysUtils;

const
  /// <summary>Normierte Namen (klein, ohne Trenner) von Schlüsseln mit Zugangsdaten.</summary>
  cCredentialKeys: array[0..30] of string = ('password', 'passwort', 'passwd', 'pwd', 'pass', 'kennwort',
    'token', 'apitoken', 'accesstoken', 'authtoken', 'bearertoken', 'privatetoken', 'personalaccesstoken',
    'refreshtoken', 'idtoken', 'apikey', 'secret', 'clientsecret', 'secretkey', 'privatekey', 'credential',
    'credentials', 'zugangsdaten', 'user', 'username', 'benutzer', 'benutzername', 'login', 'auth',
    'authorization', 'cookie');

function Normalized(const AName: string): string;
var
  mCh: Char;
begin
  Result := '';
  for mCh in AName do
  begin
    if (mCh <> '-') and (mCh <> '_') and (mCh <> '.') and (mCh <> ' ') then
    begin
      Result := Result + mCh;
    end;
  end;
  Result := LowerCase(Result);
end;

function IsSeparator(ACh: Char): Boolean;
begin
  Result := (ACh = '\') or (ACh = '/');
end;

function IsLetter(ACh: Char): Boolean;
begin
  Result := ((ACh >= 'A') and (ACh <= 'Z')) or ((ACh >= 'a') and (ACh <= 'z'));
end;

{ TTextCheckin }

class function TTextCheckin.IsCredentialKey(const AKey: string): Boolean;
var
  mName, mItem: string;
begin
  mName := Normalized(AKey);
  for mItem in cCredentialKeys do
  begin
    if mName = mItem then
    begin
      Exit(True);
    end;
  end;
  Result := False;
end;

// Benutzer oder Kennwort im Authority-Teil (https://user:pass@host)?
function HasAuthorityCredentials(const AValue: string): Boolean;
var
  mScheme, mStop, mIndex: Integer;
begin
  mScheme := Pos('://', AValue);
  if mScheme = 0 then
  begin
    Exit(False);
  end;
  mStop := Length(AValue) + 1;
  for mIndex := mScheme + 3 to Length(AValue) do
  begin
    if CharInSet(AValue[mIndex], ['/', '?', '#']) then
    begin
      mStop := mIndex;
      Break;
    end;
  end;
  Result := Pos('@', Copy(AValue, mScheme + 3, mStop - mScheme - 3)) > 0;
end;

// Abfrageteil ohne ? und ohne Fragment; '' ohne Abfrage.
function QueryOf(const AValue: string): string;
var
  mIndex: Integer;
begin
  mIndex := Pos('?', AValue);
  if mIndex = 0 then
  begin
    Exit('');
  end;
  Result := Copy(AValue, mIndex + 1, MaxInt);
  mIndex := Pos('#', Result);
  if mIndex > 0 then
  begin
    Result := Copy(Result, 1, mIndex - 1);
  end;
end;

// Name eines Abfrageparameters ("token" aus "token=abc").
function ParameterName(const APair: string): string;
var
  mEquals: Integer;
begin
  Result := APair;
  mEquals := Pos('=', Result);
  if mEquals > 0 then
  begin
    Result := Copy(Result, 1, mEquals - 1);
  end;
end;

class function TTextCheckin.HasUrlCredentials(const AValue: string): Boolean;
var
  mQuery: string;
  mIndex, mStart: Integer;
begin
  if HasAuthorityCredentials(AValue) then
  begin
    Exit(True);
  end;
  mQuery := QueryOf(AValue);
  mStart := 1;
  for mIndex := 1 to Length(mQuery) + 1 do
  begin
    if (mIndex > Length(mQuery)) or CharInSet(mQuery[mIndex], ['&', ';']) then
    begin
      if IsCredentialKey(ParameterName(Copy(mQuery, mStart, mIndex - mStart))) then
      begin
        Exit(True);
      end;
      mStart := mIndex + 1;
    end;
  end;
  Result := False;
end;

class function TTextCheckin.IsMachinePath(const APath: string): Boolean;
var
  mPath: string;
begin
  mPath := Trim(APath);
  if (Length(mPath) >= 2) and IsLetter(mPath[1]) and (mPath[2] = ':') then
  begin
    Exit(True);
  end;
  Result := (Length(mPath) >= 3) and IsSeparator(mPath[1]) and IsSeparator(mPath[2]) and not IsSeparator(mPath[3]) and
    (mPath[3] <> '*');
end;

end.
