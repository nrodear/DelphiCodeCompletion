// Runs inside VS Code against a copy of test/workspaces/TwoProjects (see .vscode-test.mjs): two projects in the
// folder, a third in a subfolder that this test adds, and the settings of the folder name ProjB.dproj.
// The command "Select Project" must list the three, write the choice into the settings of the folder, and the
// server must load the chosen project without a restart. The list window is replaced, so the test makes the choice.

import * as assert from 'node:assert';
import * as fs from 'node:fs';
import * as path from 'node:path';
import * as vscode from 'vscode';
import { byDepthThenName, names } from '../../src/selectProject';
import { sleep, startWith } from '../helpers';
import { loadedProjects, ServerLog } from '../settings/serverLog';

interface Item extends vscode.QuickPickItem {
  value?: string;
}

const clear = 'Let the server choose';

suite('dpcc: Select Project', () => {
  const window = vscode.window as unknown as Record<string, unknown>;
  const original = window.showQuickPick;
  let folder: vscode.WorkspaceFolder;
  let log: ServerLog;
  let offered: Item[] = [];
  let wanted: string | undefined;

  /// Runs the command; the list window answers with the entry labelled `label`, or is closed without a choice.
  async function select(label: string | undefined): Promise<void> {
    wanted = label;
    offered = [];
    await vscode.commands.executeCommand('dpcc.selectProject');
    assert.ok(offered.length > 0, 'the command showed no list');
  }

  function setting(): unknown {
    return vscode.workspace.getConfiguration('dpcc', folder.uri).inspect('projectFile')?.workspaceFolderValue;
  }

  function onDisk(): Record<string, unknown> {
    const file = path.join(folder.uri.fsPath, '.vscode', 'settings.json');
    return JSON.parse(fs.readFileSync(file, 'utf8')) as Record<string, unknown>;
  }

  /// Waits until the server has loaded the project `file` once more than `before` times.
  async function loaded(file: string, before: number): Promise<void> {
    const started = Date.now();
    for (;;) {
      if (loads(file) > before) {
        return;
      }
      assert.ok(Date.now() - started < 60_000, `the server did not load ${file} within 60 s`);
      await sleep(500);
    }
  }

  function loads(file: string): number {
    return loadedProjects(log.lines(), 'SelectProject').filter((line) => line.includes(`\\${file}`)).length;
  }

  suiteSetup(async function () {
    this.timeout(180_000);
    const first = vscode.workspace.workspaceFolders?.[0];
    assert.ok(first, 'no workspace folder');
    folder = first;
    assert.strictEqual(path.basename(folder.uri.fsPath), 'SelectProject', 'not the copy of the workspace');

    // Third project in a subfolder: ProjA under another name; the bytes stay as they are (BOM, CRLF).
    const sub = path.join(folder.uri.fsPath, 'Sub');
    fs.mkdirSync(sub, { recursive: true });
    for (const name of ['ProjA.dproj', 'ProjA.dpr', 'uProjA.pas']) {
      const text = fs.readFileSync(path.join(folder.uri.fsPath, name), 'latin1').replaceAll('ProjA', 'ProjC');
      fs.writeFileSync(path.join(sub, name.replace('ProjA', 'ProjC')), text, 'latin1');
    }

    window.showQuickPick = async (items: Item[] | Thenable<Item[]>): Promise<Item | undefined> => {
      offered = await items;
      return offered.find((item) => item.label === wanted);
    };
    await startWith('uProjB.pas');
    log = await ServerLog.find();
    await log.settled(1);
    assert.ok(loads('ProjB.dproj') > 0, 'the server did not start with ProjB.dproj');
  });

  suiteTeardown(() => {
    window.showQuickPick = original;
  });

  test('the list holds the projects of the folder, nearest first, and marks the one in use', async () => {
    await select(undefined);
    offered.forEach((item) => console.log(`offered: ${item.label} [${item.description ?? ''}]`));
    assert.deepStrictEqual(
      offered.map((item) => item.label),
      ['ProjA.dproj', 'ProjB.dproj', 'Sub/ProjC.dproj', clear],
    );
    assert.deepStrictEqual(
      offered.map((item) => item.description),
      ['', 'current', '', ''],
    );
    assert.strictEqual(setting(), 'ProjB.dproj', 'closing the list changed the setting');
  });

  test('the choice goes into the settings of the folder and the server loads that project', async () => {
    const before = loads('Sub\\ProjC.dproj');
    await select('Sub/ProjC.dproj');
    assert.strictEqual(setting(), 'Sub/ProjC.dproj');
    assert.strictEqual(onDisk()['dpcc.projectFile'], 'Sub/ProjC.dproj');
    await loaded('Sub\\ProjC.dproj', before);
  });

  test('another choice replaces it, and the same server loads the other project', async () => {
    const before = loads('ProjA.dproj');
    await select('ProjA.dproj');
    assert.strictEqual(setting(), 'ProjA.dproj');
    await loaded('ProjA.dproj', before);
    assert.deepStrictEqual(
      offered.map((item) => item.description),
      ['', '', 'current', ''],
      'the list did not mark Sub/ProjC.dproj, which was in use when it opened',
    );
  });

  test('"Let the server choose" removes the setting and leaves the others', async () => {
    await select(clear);
    assert.strictEqual(setting(), undefined);
    const rest = onDisk();
    assert.ok(!('dpcc.projectFile' in rest), 'dpcc.projectFile is still in the file');
    assert.ok('dpcc.delphiVersion' in rest && 'dpcc.rtlSourcePath' in rest, 'other settings were removed');
    await select(undefined);
    assert.deepStrictEqual(
      offered.map((item) => item.label),
      ['ProjA.dproj', 'ProjB.dproj', 'Sub/ProjC.dproj'],
      'without the setting there is nothing to remove',
    );
  });

  test('projects sort by depth, then by name', () => {
    const sorted = ['b/c/X.dproj', 'Zeta.dproj', 'a/Y.dproj', 'alpha.dproj'].sort(byDepthThenName);
    assert.deepStrictEqual(sorted, ['alpha.dproj', 'Zeta.dproj', 'a/Y.dproj', 'b/c/X.dproj']);
  });

  test('the setting names a file relative or absolute, with either slash and any case', () => {
    const root = 'C:\\Work\\Folder';
    assert.strictEqual(names('Sub/ProjC.dproj', root, 'Sub/ProjC.dproj'), true);
    assert.strictEqual(names('sub\\projc.DPROJ', root, 'Sub/ProjC.dproj'), true);
    assert.strictEqual(names('C:\\Work\\Folder\\Sub\\ProjC.dproj', root, 'Sub/ProjC.dproj'), true);
    assert.strictEqual(names('ProjC.dproj', root, 'Sub/ProjC.dproj'), false);
    assert.strictEqual(names('  ', root, 'Sub/ProjC.dproj'), false);
  });
});
