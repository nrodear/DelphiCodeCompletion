unit dpcc.Core.Lsp.ServerExe.WithoutSetup.Tests;

// Ohne Setup (r6): dpcc sucht dpcc.LspServer.exe nicht mehr im Aufbau des früheren Setups ({app}\server\win64 bzw.
// win32), und die Meldungen zur fehlenden EXE nennen statt der Setup-Komponente den Weg über das ZIP oder den eigenen
// Bau: die Zeile fürs dpcc.log (TDpccLspServerExe.MissingLine) und der Hinweis „Nicht wählbar“ auf der Seite dpcc in
// beiden Sprachen. Ohne EXE und ohne Dateisystem.

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  TDpccServerExeWithoutSetupTests = class
  public
    /// <summary>Plugin unter {app}\bpl\d13 bzw. d12: kein Ort unter {app}\server, nur neben dem Plugin; auf 32- und
    /// 64-Bit-Windows.</summary>
    [Test]
    procedure NoSetupFolders;
    /// <summary>Grenze: Der Entwicklungsbaum bleibt (Output\Win64 und Win32 je Konfiguration, zuletzt neben dem
    /// Plugin).</summary>
    [Test]
    procedure DevelopmentTreeStays;
    /// <summary>Eine EXE nur im früheren Setup-Ordner wird nicht gefunden, eine neben dem Plugin schon, auch wenn sie
    /// älter ist.</summary>
    [Test]
    procedure ExeInSetupFolderIsIgnored;
    /// <summary>MissingLine nennt ZIP und eigenen Bau, nicht das Setup, und keinen Pfad.</summary>
    [Test]
    procedure MissingLineNamesZipOrBuild;
    /// <summary>Hinweis „Nicht wählbar“ auf der Seite dpcc: Deutsch und Englisch ohne Setup, mit ZIP und Bau.
    /// </summary>
    [Test]
    procedure SettingsHintNamesZipOrBuild;
  end;

implementation

uses
  System.SysUtils,
  System.StrUtils,
  System.Generics.Collections,
  dpcc.Core.Lsp.ServerExe,
  dpcc.UI.Strings,
  dpcc.UI.Settings.Strings;

const
  cSetupPlugin = 'C:\Programme\dpcc\bpl\d13\dpcc.Plugin370.bpl';
  cSetupExe = 'C:\Programme\dpcc\server\win64\dpcc.LspServer.exe';
  cBesideExe = 'C:\Programme\dpcc\bpl\d13\dpcc.LspServer.exe';

{ TDpccServerExeWithoutSetupTests }

procedure TDpccServerExeWithoutSetupTests.NoSetupFolders;
const
  cPlugins: array[0..1] of string = (
    'C:\Programme\dpcc\bpl\d13\dpcc.Plugin370.bpl',
    'C:\Programme\dpcc\bpl\d12\dpcc.Plugin290.bpl');
var
  mPlugin, mPath: string;
  mIs64: Boolean;
  mOwn: TArray<string>;
begin
  for mPlugin in cPlugins do
  begin
    for mIs64 := False to True do
    begin
      mOwn := TDpccLspServerExe.Candidates(mPlugin, mIs64);
      Assert.AreEqual(1, Integer(Length(mOwn)), mPlugin);
      Assert.AreEqual(ExtractFilePath(mPlugin) + TDpccLspServerExe.cServerExe, mOwn[0], 'neben dem Plugin');
      for mPath in mOwn do
      begin
        Assert.IsFalse(ContainsText(mPath, '\server\'), 'kein Setup-Ordner: ' + mPath);
      end;
    end;
  end;
end;

procedure TDpccServerExeWithoutSetupTests.DevelopmentTreeStays;
var
  mOwn: TArray<string>;
begin
  mOwn := TDpccLspServerExe.Candidates('D:\Baum\Output\Win32\Debug\Bpl\dpcc.Plugin370.bpl', True);
  Assert.AreEqual(5, Integer(Length(mOwn)), 'Win64 Debug und Release, Win32 ebenso, Nachbar');
  Assert.AreEqual('D:\Baum\Output\Win64\Debug\Bin\dpcc.LspServer.exe', mOwn[0], '64 Bit zuerst');
  Assert.AreEqual('D:\Baum\Output\Win32\Release\Bin\dpcc.LspServer.exe', mOwn[3], 'Win32 Release');
  Assert.AreEqual('D:\Baum\Output\Win32\Debug\Bpl\dpcc.LspServer.exe', mOwn[4], 'zuletzt neben dem Plugin');
end;

procedure TDpccServerExeWithoutSetupTests.ExeInSetupFolderIsIgnored;
var
  mTimes: TDictionary<string, TDateTime>;
  mFileTime: TDpccFileTimeFunc;
begin
  mTimes := TDictionary<string, TDateTime>.Create;
  try
    mFileTime :=
      function(const AFileName: string; out ATime: TDateTime): Boolean
      begin
        Result := mTimes.TryGetValue(UpperCase(AFileName), ATime);
      end;
    mTimes.Add(UpperCase(cSetupExe), EncodeDate(2026, 12, 10));
    Assert.AreEqual('', TDpccLspServerExe.Locate(cSetupPlugin, True, mFileTime), 'nur im Setup-Ordner');
    Assert.AreEqual('', TDpccLspServerExe.Locate(cSetupPlugin, False, mFileTime), 'nur im Setup-Ordner, 32 Bit');
    mTimes.Add(UpperCase(cBesideExe), EncodeDate(2026, 12, 1));
    Assert.AreEqual(cBesideExe, TDpccLspServerExe.Locate(cSetupPlugin, True, mFileTime),
      'neben dem Plugin, obwohl älter');
  finally
    mFileTime := nil;
    mTimes.Free;
  end;
end;

procedure TDpccServerExeWithoutSetupTests.MissingLineNamesZipOrBuild;
var
  mLine: string;
begin
  mLine := TDpccLspServerExe.MissingLine;
  Assert.AreEqual('Betriebsart Server: dpcc.LspServer.exe wurde nicht gefunden (die EXE aus dem ZIP neben das Plugin ' +
    'legen oder selbst bauen); es arbeitet der eingebaute Sprachserver von dpcc', mLine);
  Assert.IsFalse(ContainsText(mLine, 'Setup'), 'kein Setup: ' + mLine);
  Assert.IsFalse(mLine.Contains(':\') or mLine.Contains('\\'), 'kein Pfad: ' + mLine);
end;

procedure TDpccServerExeWithoutSetupTests.SettingsHintNamesZipOrBuild;
var
  mOld, mLanguage: TDpccLanguage;
  mText: string;
begin
  mOld := TDpccStrings.Language;
  try
    for mLanguage := Low(TDpccLanguage) to High(TDpccLanguage) do
    begin
      TDpccStrings.Language := mLanguage;
      mText := TDpccSettingsStrings.Text(TDpccSettingsTextId.SettingsModeServerMissing);
      Assert.IsFalse(ContainsText(mText, 'setup'), 'kein Setup: ' + mText);
      Assert.Contains(mText, 'dpcc.LspServer.exe');
      Assert.Contains(mText, 'ZIP');
    end;
    TDpccStrings.Language := Low(TDpccLanguage);
    Assert.AreEqual('Nicht wählbar: dpcc.LspServer.exe wurde nicht gefunden (die EXE aus dem ZIP neben das Plugin ' +
      'legen oder selbst bauen).', TDpccSettingsStrings.Text(TDpccSettingsTextId.SettingsModeServerMissing));
    TDpccStrings.Language := High(TDpccLanguage);
    Assert.AreEqual('Not available: dpcc.LspServer.exe was not found (put the EXE from the ZIP next to the plugin or ' +
      'build it yourself).', TDpccSettingsStrings.Text(TDpccSettingsTextId.SettingsModeServerMissing));
  finally
    TDpccStrings.Language := mOld;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TDpccServerExeWithoutSetupTests);

end.
