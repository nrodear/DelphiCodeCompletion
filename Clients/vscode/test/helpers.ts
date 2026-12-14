// Shared by the tests: finds the server, opens uDpccRoutinen.pas of examples/DpccDemo and waits for the server.
// startWith serves the tests of the settings, which open their own workspaces.

import * as assert from 'node:assert';
import * as fs from 'node:fs';
import * as path from 'node:path';
import * as vscode from 'vscode';

const repository = path.resolve(__dirname, '..', '..', '..', '..');

/// Line of the demo unit that the tests look at and, for typing situations, replace in memory.
export const body = 'Result := ADataSet.FieldByName(AFeld)';

function serverPath(): string {
  const candidates = [
    process.env.DPCC_TEST_SERVER ?? '',
    path.join(repository, 'Output', 'Win64', 'Debug', 'Bin', 'dpcc.LspServer.exe'),
    path.join(repository, 'Output', 'Win32', 'Debug', 'Bin', 'dpcc.LspServer.exe'),
  ];
  const found = candidates.find((candidate) => candidate !== '' && fs.existsSync(candidate));
  assert.ok(found, 'dpcc.LspServer.exe not found; set DPCC_TEST_SERVER');
  return found;
}

export function positionIn(
  document: vscode.TextDocument,
  anchor: string,
  needle: string,
  offset: number,
): vscode.Position {
  const text = document.getText();
  const start = text.indexOf(anchor);
  assert.ok(start >= 0, `anchor not found: ${anchor}`);
  const index = text.indexOf(needle, start);
  assert.ok(index >= 0, `needle not found: ${needle}`);
  return document.positionAt(index + offset);
}

export function labelOf(item: vscode.CompletionItem): string {
  return typeof item.label === 'string' ? item.label : item.label.label;
}

/// Entries of the server: VS Code adds the words of the document as kind Text while the server has no answer.
export function fromServer(list: vscode.CompletionList): vscode.CompletionItem[] {
  return list.items.filter((item) => item.kind !== vscode.CompletionItemKind.Text);
}

export async function sleep(milliseconds: number): Promise<void> {
  await new Promise((resolve) => setTimeout(resolve, milliseconds));
}

export async function complete(
  document: vscode.TextDocument,
  position: vscode.Position,
  trigger?: string,
): Promise<vscode.CompletionList> {
  return vscode.commands.executeCommand<vscode.CompletionList>(
    'vscode.executeCompletionItemProvider',
    document.uri,
    position,
    trigger,
  );
}

let opened: Promise<vscode.TextDocument> | undefined;

/// Opens the demo unit once and resolves when the server answers. Allow up to 180 s.
export function openDemo(): Promise<vscode.TextDocument> {
  opened ??= open();
  return opened;
}

/// Sets the server under test in the user settings of the test profile, opens `unit` of the first workspace folder
/// and activates the extension.
export async function startWith(unit: string): Promise<vscode.TextDocument> {
  // DPCC_TEST_SHIPPED=1 leaves the setting empty: the extension then takes the server from its folder "server".
  const exe = process.env.DPCC_TEST_SHIPPED === '1' ? undefined : serverPath();
  console.log(`server: ${exe ?? 'shipped with the extension'}`);
  await vscode.workspace.getConfiguration().update('dpcc.server.path', exe, vscode.ConfigurationTarget.Global);

  const folder = vscode.workspace.workspaceFolders?.[0];
  assert.ok(folder, 'no workspace folder');
  const document = await vscode.workspace.openTextDocument(vscode.Uri.joinPath(folder.uri, unit));
  await vscode.window.showTextDocument(document);
  // Next to the extension Pascal (DPCC_TEST_PASCAL=1) the unit may carry its language "pascal"; dpcc serves both.
  const languages = process.env.DPCC_TEST_PASCAL === '1' ? ['objectpascal', 'pascal'] : ['objectpascal'];
  assert.ok(languages.includes(document.languageId), `unexpected language: ${document.languageId}`);

  const extension = vscode.extensions.getExtension('nrodear.dpcc');
  assert.ok(extension, 'extension nrodear.dpcc not loaded');
  await extension.activate();
  return document;
}

async function open(): Promise<vscode.TextDocument> {
  const document = await startWith('uDpccRoutinen.pas');
  await waitForServer(document);
  return document;
}

/// Resolves when the server completes in the demo unit: at the start, and again after the server was started anew.
export async function waitForServer(document: vscode.TextDocument): Promise<void> {
  // The first answers arrive when the server has read the project and the RTL sources.
  const position = positionIn(document, body, 'FieldByName', 0);
  const started = Date.now();
  for (;;) {
    const list = await complete(document, position);
    if (fromServer(list).some((item) => labelOf(item).startsWith('FieldByName'))) {
      console.log(`ready after ${Date.now() - started} ms`);
      return;
    }
    assert.ok(Date.now() - started < 150_000, 'no completion from the server within 150 s');
    await sleep(1000);
  }
}

/// Opens another unit of the demo project; the server must be ready (openDemo).
export async function openUnit(name: string): Promise<vscode.TextDocument> {
  const folder = vscode.workspace.workspaceFolders?.[0];
  assert.ok(folder, 'no workspace folder');
  const document = await vscode.workspace.openTextDocument(vscode.Uri.joinPath(folder.uri, name));
  await vscode.window.showTextDocument(document);
  return document;
}

const anchorLines = new Map<string, number>();

/// Replaces in memory the line that holds `anchor` by `typed`; "|" marks the cursor. Returns the cursor position.
/// The line is looked up once per document and anchor, so later calls replace the same line again.
export async function type(document: vscode.TextDocument, typed: string, anchor: string = body): Promise<vscode.Position> {
  const key = `${document.uri.toString()}#${anchor}`;
  let line = anchorLines.get(key);
  if (line === undefined) {
    line = positionIn(document, anchor, anchor, 0).line;
    anchorLines.set(key, line);
  }
  const column = typed.indexOf('|');
  assert.ok(column >= 0, `no cursor mark in: ${typed}`);
  const edit = new vscode.WorkspaceEdit();
  edit.replace(document.uri, document.lineAt(line).range, typed.replace('|', ''));
  assert.ok(await vscode.workspace.applyEdit(edit), 'edit not applied');
  return new vscode.Position(line, column);
}

/// Takes back all changes made in memory; nothing is written to disk.
export async function revert(document: vscode.TextDocument): Promise<void> {
  await vscode.window.showTextDocument(document);
  await vscode.commands.executeCommand('workbench.action.files.revert');
}
