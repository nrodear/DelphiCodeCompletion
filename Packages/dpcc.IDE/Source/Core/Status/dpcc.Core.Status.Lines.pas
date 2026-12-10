unit dpcc.Core.Status.Lines;

// Phase des Servers für das dpcc-Statusfeld (#591), ohne VCL und Open Tools API:
// nicht gestartet, wird gestartet, läuft, beendet, Start fehlgeschlagen.

interface

type
{$SCOPEDENUMS ON}
  TDpccServerPhase = (NotStarted, Starting, Running, Stopped, Failed);
{$SCOPEDENUMS OFF}

implementation

end.