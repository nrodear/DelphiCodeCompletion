// Command "Select Project": lists the project files (.dproj) of the workspace folders and writes the choice into
// the setting dpcc.projectFile of its folder. The server takes the changed setting without a restart.

import * as path from 'node:path';
import * as vscode from 'vscode';

const section = 'dpcc';
const key = 'projectFile';
// Folders the IDE and other tools fill with copies; a project in there is never the one meant.
const exclude = '**/{__history,__recovery,node_modules,.git}/**';
const limit = 1000;

interface Entry extends vscode.QuickPickItem {
  folder: vscode.WorkspaceFolder;
  /// Value for the setting: the path relative to the folder; undefined removes the setting.
  value: string | undefined;
}

/// Nearest first: a project in the folder itself before one in a subfolder, then by name.
export function byDepthThenName(a: string, b: string): number {
  const depth = a.split('/').length - b.split('/').length;
  return depth !== 0 ? depth : a.localeCompare(b, undefined, { sensitivity: 'base' });
}

/// True if the setting `current` (relative to `root` or absolute, either kind of slash) names the file `relative`.
export function names(current: string, root: string, relative: string): boolean {
  if (current.trim() === '') {
    return false;
  }
  const wanted = path.resolve(root, current.trim());
  return wanted.toLowerCase() === path.resolve(root, relative).toLowerCase();
}

function currentOf(folder: vscode.WorkspaceFolder): string {
  const value: unknown = vscode.workspace.getConfiguration(section, folder.uri).get(key);
  return typeof value === 'string' ? value : '';
}

async function entriesOf(folder: vscode.WorkspaceFolder, several: boolean): Promise<Entry[]> {
  const pattern = new vscode.RelativePattern(folder, '**/*.dproj');
  const files = await vscode.workspace.findFiles(pattern, exclude, limit);
  const root = folder.uri.fsPath;
  const current = currentOf(folder);
  const entries: Entry[] = files
    .map((file) => path.relative(root, file.fsPath).split(path.sep).join('/'))
    .sort(byDepthThenName)
    .map((value) => {
      const marks = [several ? folder.name : '', names(current, root, value) ? vscode.l10n.t('current') : ''];
      return { label: value, description: marks.filter((mark) => mark !== '').join(' · '), folder, value };
    });
  if (entries.length > 0 && current.trim() !== '') {
    entries.push({
      label: vscode.l10n.t('Let the server choose'),
      description: several ? folder.name : '',
      detail: vscode.l10n.t('Removes the setting dpcc.projectFile of the folder.'),
      folder,
      value: undefined,
    });
  }
  return entries;
}

export async function selectProject(): Promise<void> {
  const folders = (vscode.workspace.workspaceFolders ?? []).filter((folder) => folder.uri.scheme === 'file');
  if (folders.length === 0) {
    void vscode.window.showInformationMessage(
      vscode.l10n.t('dpcc: Open a folder first; the project is chosen per workspace folder.'),
    );
    return;
  }
  const entries = (await Promise.all(folders.map((folder) => entriesOf(folder, folders.length > 1)))).flat();
  if (entries.length === 0) {
    void vscode.window.showInformationMessage(
      vscode.l10n.t('dpcc: No project file (.dproj) found in the workspace.'),
    );
    return;
  }
  const choice = await vscode.window.showQuickPick(entries, {
    placeHolder: vscode.l10n.t('Project file (.dproj) the language server takes for the folder'),
    matchOnDescription: true,
  });
  if (choice === undefined) {
    return;
  }
  await vscode.workspace
    .getConfiguration(section, choice.folder.uri)
    .update(key, choice.value, vscode.ConfigurationTarget.WorkspaceFolder);
}
