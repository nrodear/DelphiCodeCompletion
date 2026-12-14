// Other extensions that bring a language server of their own for Delphi files. With one of them enabled next to dpcc
// both answer the same request, and VS Code shows the entries of both. dpcc only tells the user; it switches nothing
// off, because running both can be wanted (the other one reports errors, which dpcc does not).

import * as vscode from 'vscode';

export interface Rival {
  /// Identifier of the extension: publisher.name. VS Code compares it without regard to case.
  readonly id: string;
  readonly title: string;
}

export const rivals: readonly Rival[] = [
  { id: 'EmbarcaderoTechnologies.delphilsp', title: 'DelphiLSP' },
  { id: 'Wosi.omnipascal', title: 'OmniPascal' },
];

/// Command of VS Code that fills the search field of the Extensions view.
export const searchCommand = 'workbench.extensions.search';
/// Key in the global memory of the extension: identifiers the user wants no further message about.
export const hiddenKey = 'coexistence.hidden';

/// English text and key of the translations in the folder l10n; {0} is the title of the other extension.
export const warning =
  'dpcc: The extension {0} is enabled too. Both serve Delphi files, so completion entries, hovers and jump targets ' +
  'can appear twice. Disable one of the two, for example for this workspace only.';

/// The part of a Memento that is used here; so a test can pass its own.
export interface Memory {
  get<T>(key: string, defaultValue: T): T;
  update(key: string, value: unknown): Thenable<void>;
}

/// The known extensions that are installed and enabled in this window. VS Code does not list a disabled one.
export function enabledRivals(): Rival[] {
  return rivals.filter((rival) => vscode.extensions.getExtension(rival.id) !== undefined);
}

/// Identifiers the user chose "Don't Show Again" for. Anything else that may sit in the memory is left out.
export function hiddenIds(memory: Memory): string[] {
  const stored: unknown = memory.get<unknown>(hiddenKey, []);
  return Array.isArray(stored) ? stored.filter((entry): entry is string => typeof entry === 'string') : [];
}

export async function hide(memory: Memory, id: string): Promise<void> {
  const hidden = hiddenIds(memory);
  if (!hidden.includes(id)) {
    await memory.update(hiddenKey, [...hidden, id]);
  }
}

/// Brings `told` in line with `found` and returns the extensions that are new since the last call. An extension that
/// is gone leaves `told`, so it is named again when it comes back.
export function newlyFound(found: readonly Rival[], told: Set<string>): Rival[] {
  for (const id of [...told]) {
    if (!found.some((rival) => rival.id === id)) {
      told.delete(id);
    }
  }
  const fresh = found.filter((rival) => !told.has(rival.id));
  fresh.forEach((rival) => told.add(rival.id));
  return fresh;
}

/// Names each such extension once: always in the output channel, and in a message unless the user turned it off.
/// Looks again whenever extensions are installed, removed, enabled or disabled.
export function watchRivals(context: vscode.ExtensionContext, log: vscode.LogOutputChannel): void {
  const told = new Set<string>();
  const check = (): void => {
    for (const rival of newlyFound(enabledRivals(), told)) {
      const message = vscode.l10n.t(warning, rival.title);
      log.warn(`${message} (${rival.id})`);
      if (!hiddenIds(context.globalState).includes(rival.id)) {
        void tell(context, rival, message);
      }
    }
  };
  context.subscriptions.push(vscode.extensions.onDidChange(check));
  check();
}

async function tell(context: vscode.ExtensionContext, rival: Rival, message: string): Promise<void> {
  const show = vscode.l10n.t('Show Extension');
  const never = vscode.l10n.t("Don't Show Again");
  const choice = await vscode.window.showWarningMessage(message, show, never);
  if (choice === show) {
    await vscode.commands.executeCommand(searchCommand, `@id:${rival.id}`);
  } else if (choice === never) {
    await hide(context.globalState, rival.id);
  }
}
