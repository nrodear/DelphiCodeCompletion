unit dpcc.Common.Editing.CodeActions;

// Code-Aktion samt Teilen: seit dem Rückbau R2 (K3) in dpcc.Common.Editing.Contract, hier nur noch Aliase für die
// bisherigen Nutzer. Die Code-Aktionen selbst (Regel unterdrücken, try/finally ergänzen, uses-Aktionen, Zuweisungen
// umkehren, String-Literal) hatten keinen Aufrufer mehr und sind entfernt, mit ihnen Editing.UsesActions,
// Editing.GuardFree und Editing.AssignmentSwap.

interface

uses
  dpcc.Common.Editing.Contract;

const
  cRewriteKind = dpcc.Common.Editing.Contract.cRewriteKind;

type
  /// <summary>Seit dem Rückbau R2 (K3) in dpcc.Common.Editing.Contract; hier nur noch Aliase für die
  /// bisherigen Nutzer.</summary>
  TFileTextEdits = dpcc.Common.Editing.Contract.TFileTextEdits;
  TCodeActionChoice = dpcc.Common.Editing.Contract.TCodeActionChoice;
  TCodeAction = dpcc.Common.Editing.Contract.TCodeAction;

implementation

end.
