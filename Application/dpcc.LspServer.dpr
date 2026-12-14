program dpcc.LspServer;

{$APPTYPE CONSOLE}

{$R *.res}

// dpcc als eigenständiger Language Server über stdin/stdout: derselbe Completion-Server wie im Plugin
// (Shell.Composition.CompletionServer), dazu der Dialekt der RAD-Studio-IDE, documentSymbol und das Lesen der
// Projektdaten aus workspace/didChangeConfiguration. Es startet ihn das Plugin (Betriebsart Server, als Kindprozess)
// oder ein fremder Editor (VS Code, Neovim …); die Umleitung von DelphiLSP.exe gibt es nicht mehr. Wer sich als
// "RAD Studio" meldet, bekommt weiter die Form von DelphiLSP. Alle Units sind statisch gelinkt (keine
// Laufzeit-Packages); gebaut für Win32 und Win64.
// Beschreibung: docs\de\lsp-server.md.

// 8 MB Stapel je Thread statt 1 MB (#1094): Parser und Namensauflösung begrenzen ihre Tiefe selbst, das ist das
// Netz darunter. Belegt wird nur, was ein Thread wirklich braucht.
{$MAXSTACKSIZE $00800000}
// 4 GB Adressraum unter Win32 wie bds.exe (LARGEADDRESSAWARE).
{$SETPEFLAGS $20}

uses
  Shell.LspServer.Main in '..\Packages\dpcc.Server\Source\LspServer\Shell.LspServer.Main.pas',
  Shell.LspServer.Options in '..\Packages\dpcc.Server\Source\LspServer\Shell.LspServer.Options.pas',
  Shell.LspServer.FileLog in '..\Packages\dpcc.Server\Source\LspServer\Shell.LspServer.FileLog.pas',
  Shell.LspServer.StdStreams in '..\Packages\dpcc.Server\Source\LspServer\Shell.LspServer.StdStreams.pas',
  Shell.LspServer.Host in '..\Packages\dpcc.Server\Source\LspServer\Shell.LspServer.Host.pas',
  Shell.LspServer.RadStudio.Dialect in '..\Packages\dpcc.Server\Source\LspServer\Shell.LspServer.RadStudio.Dialect.pas',
  Shell.LspServer.RadStudio.Dialect.Syntax in '..\Packages\dpcc.Server\Source\LspServer\Shell.LspServer.RadStudio.Dialect.Syntax.pas',
  Shell.LspServer.RadStudio.Dialect.Symbols in '..\Packages\dpcc.Server\Source\LspServer\Shell.LspServer.RadStudio.Dialect.Symbols.pas',
  Shell.LspServer.RadStudio.Dialect.Hover in '..\Packages\dpcc.Server\Source\LspServer\Shell.LspServer.RadStudio.Dialect.Hover.pas',
  Shell.LspServer.RadStudio.Dialect.Completion in '..\Packages\dpcc.Server\Source\LspServer\Shell.LspServer.RadStudio.Dialect.Completion.pas',
  Shell.LspServer.RadStudio.Settings in '..\Packages\dpcc.Server\Source\LspServer\Shell.LspServer.RadStudio.Settings.pas',
  Shell.LspServer.DocumentSymbols in '..\Packages\dpcc.Server\Source\LspServer\Shell.LspServer.DocumentSymbols.pas';

begin
  ExitCode := TLspServerMain.Run;
end.
