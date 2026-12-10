unit dpcc.UI.Foundation.Module;

// Meldet das Modul der UI-Units bei TDpccPluginModules an (S7b): Beim Entladen gibt dpcc.IDE.Completion.Leftovers
// Popups, Hinweisfenster und die Optionsseite frei, die noch an Fenstern der IDE hängen. Deren Klassen liegen in
// diesem Modul; ohne Anmeldung blieben sie liegen und die IDE riefe beim Beenden entladenen Code auf.
// Seit pk4 liegen die UI- und die Core-Units in einem Package (dpcc.IDE), in den Tests im Modul der Exe: Dann hat
// dpcc.Core.Diagnostics.PluginModules das Modul schon angemeldet, und diese Unit meldet es weder an noch ab. Sonst
// fehlte es nach ihrer finalization, solange die Core-Units noch finalisiert werden.

interface

implementation

uses
  dpcc.Core.Diagnostics.PluginModules;

var
  /// <summary>Hat diese Unit das Modul angemeldet (und meldet es darum auch wieder ab)?</summary>
  Added: Boolean;

initialization
  Added := not TDpccPluginModules.Contains(HInstance);
  if Added then
  begin
    TDpccPluginModules.Add(HInstance);
  end;

finalization
  if Added then
  begin
    TDpccPluginModules.Remove(HInstance);
  end;

end.
