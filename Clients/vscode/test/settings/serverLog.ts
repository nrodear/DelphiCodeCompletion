// Reads the protocol that the server writes below the storage of the extension (cache/Logs/LspServer/lsp-*.log).
// The tests of the settings look there for the project the server loaded and the settings it took.

import * as assert from 'node:assert';
import * as fs from 'node:fs';
import * as path from 'node:path';
import * as vscode from 'vscode';
import { sleep } from '../helpers';

/// The test profile lies in .vscode-test/user-data beside the extension (default of @vscode/test-cli).
function logFolder(): string {
  const extension = vscode.extensions.getExtension('nrodear.dpcc');
  assert.ok(extension, 'extension nrodear.dpcc not loaded');
  return path.join(
    extension.extensionPath,
    '.vscode-test',
    'user-data',
    'User',
    'globalStorage',
    'nrodear.dpcc',
    'cache',
    'Logs',
    'LspServer',
  );
}

function modified(file: string): number {
  return fs.statSync(file).mtimeMs;
}

export class ServerLog {
  private constructor(readonly file: string) {}

  /// The newest protocol written since this window started that names the first workspace folder.
  static async find(): Promise<ServerLog> {
    const folder = vscode.workspace.workspaceFolders?.[0];
    assert.ok(folder, 'no workspace folder');
    const needle = folder.uri.fsPath.toLowerCase();
    // VS Code may open the unit of the last session before the tests run, and with it the server.
    const since = Date.now() - process.uptime() * 1000 - 1000;
    const directory = logFolder();
    const started = Date.now();
    for (;;) {
      const files = fs.existsSync(directory)
        ? fs
            .readdirSync(directory)
            .filter((name) => /^lsp-.*\.log$/.test(name))
            .map((name) => path.join(directory, name))
            .filter((file) => modified(file) >= since)
        : [];
      const matching = files
        .filter((file) => fs.readFileSync(file, 'utf8').toLowerCase().includes(needle))
        .sort((a, b) => modified(b) - modified(a));
      if (matching.length > 0) {
        return new ServerLog(matching[0]);
      }
      assert.ok(Date.now() - started < 60_000, `no protocol of the server for ${folder.uri.fsPath} in ${directory}`);
      await sleep(500);
    }
  }

  lines(): string[] {
    return fs.readFileSync(this.file, 'utf8').split(/\r?\n/);
  }

  /// Lines once the server has asked for the settings after its registration of workspace/didChangeConfiguration,
  /// has the answer for `folders` folders and has written nothing for a moment (the loads it started are done).
  async settled(folders: number): Promise<string[]> {
    const started = Date.now();
    for (;;) {
      const lines = this.lines();
      const asked = lines.findIndex((line) =>
        line.includes('workspace/configuration an den Client (workspace/didChangeConfiguration)'),
      );
      const answers = asked < 0 ? 0 : lines.slice(asked).filter((line) => line.includes('Einstellungen des Editors für')).length;
      if (answers >= folders) {
        break;
      }
      assert.ok(Date.now() - started < 120_000, `the server took no settings by workspace/configuration (${this.file})`);
      await sleep(500);
    }
    let size = -1;
    while (fs.statSync(this.file).size !== size && Date.now() - started < 150_000) {
      size = fs.statSync(this.file).size;
      await sleep(2000);
    }
    return this.lines();
  }
}

/// Lines "Symbolindex für <file>.dproj" of the projects in `folder` (a folder name), in order.
export function loadedProjects(lines: string[], folder: string): string[] {
  return lines.filter((line) => line.includes('Symbolindex für') && line.includes(`\\${folder}\\`));
}

/// Last line "Einstellungen für <name>: Delphi …" of the workspace `name`; undefined without one.
export function lastSettings(lines: string[], name: string): string | undefined {
  return lines.filter((line) => line.includes(`Einstellungen für ${name}:`)).at(-1);
}

/// Lines from the last line "Einstellungen für <name>:" on: the last load of the workspace `name`.
export function lastLoad(lines: string[], name: string): string[] {
  const last = lines.map((line) => line.includes(`Einstellungen für ${name}:`)).lastIndexOf(true);
  return last < 0 ? [] : lines.slice(last);
}
