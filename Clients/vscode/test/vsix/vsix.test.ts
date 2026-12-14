// Runs inside VS Code against examples/DpccDemo with dpcc installed from a package (see .vscode-test.vsix.mjs),
// not loaded from the source folder. With the package for win32-x64 the server comes out of the package
// (DPCC_TEST_SHIPPED=1 leaves the setting dpcc.server.path empty); with the package without a server the setting
// names the server.

import * as assert from 'node:assert';
import { execFileSync } from 'node:child_process';
import * as fs from 'node:fs';
import * as path from 'node:path';
import * as vscode from 'vscode';
import { body, complete, fromServer, labelOf, openDemo, positionIn } from '../helpers';

const shipped = process.env.DPCC_TEST_SHIPPED === '1';

/// Program files of the servers this window started: children of the extension host with the name of the server.
function serverPrograms(): string[] {
  const filter = `ParentProcessId=${process.pid} AND Name='dpcc.LspServer.exe'`;
  const output = execFileSync(
    'powershell',
    ['-NoProfile', '-Command', `(Get-CimInstance Win32_Process -Filter "${filter}").ExecutablePath`],
    { encoding: 'utf8' },
  );
  return output.split(/\r?\n/).filter((entry) => entry.trim() !== '');
}

suite(`dpcc installed from the package ${shipped ? 'with' : 'without'} server`, () => {
  let document: vscode.TextDocument;
  let installed: string;

  suiteSetup(async function () {
    this.timeout(180_000);
    document = await openDemo();
    installed = vscode.extensions.getExtension('nrodear.dpcc')?.extensionPath ?? '';
  });

  test('dpcc is loaded from the folder the package was installed to', () => {
    const extensions = process.env.DPCC_TEST_EXTENSIONS ?? '';
    console.log(`installed: ${installed}`);
    assert.ok(extensions !== '', 'DPCC_TEST_EXTENSIONS not set');
    assert.strictEqual(path.dirname(installed).toLowerCase(), extensions.toLowerCase());
  });

  test('the installed folder holds the program and no sources', () => {
    const names = fs.readdirSync(installed);
    console.log(`content: ${names.join(' | ')}`);
    for (const name of ['package.json', 'dist', 'l10n', 'LICENSE.txt', 'icon.png']) {
      assert.ok(names.includes(name), `${name} missing`);
    }
    for (const name of ['src', 'test', 'out', 'tools', 'node_modules']) {
      assert.ok(!names.includes(name), `${name} was packed`);
    }
    assert.strictEqual(fs.existsSync(path.join(installed, 'server', 'dpcc.LspServer.exe')), shipped);
  });

  test('completion after the dot lists members of TDataSet', async () => {
    const list = await complete(document, positionIn(document, body, 'FieldByName', 0));
    const labels = fromServer(list).map(labelOf);
    console.log(`completion: ${labels.length} items`);
    assert.ok(labels.some((label) => label.startsWith('FieldByName')), 'FieldByName missing');
  });

  test('the server that answers is the expected program', () => {
    const programs = serverPrograms();
    console.log(`server: ${programs.join(' | ')}`);
    assert.strictEqual(programs.length, 1, 'not exactly one server of this window');
    const fromPackage = programs[0].toLowerCase().startsWith(installed.toLowerCase() + path.sep);
    assert.strictEqual(fromPackage, shipped);
  });
});
