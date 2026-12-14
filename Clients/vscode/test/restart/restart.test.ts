// Runs inside VS Code against examples/DpccDemo and ends the server process of this window, as a crash would.
// The extension must start the server again four times and leave it down after the fifth end, until the command
// "Restart Language Server" starts it. "Open Log" must show the log of the server of this window.
// The message windows are replaced before the extension starts, so the test sees what the user would be told.

import * as assert from 'node:assert';
import { execFileSync } from 'node:child_process';
import * as fs from 'node:fs';
import * as os from 'node:os';
import * as path from 'node:path';
import * as vscode from 'vscode';
import { findLog, logFolder, RestartBudget, serverIsGone } from '../../src/serverLog';
import { body, complete, fromServer, openDemo, positionIn, sleep, waitForServer } from '../helpers';

interface Shown {
  kind: 'warning' | 'error';
  message: string;
  items: unknown[];
}

/// Process ids of the servers this window started: children of the extension host with the name of the server.
function serverPids(): number[] {
  const filter = `ParentProcessId=${process.pid} AND Name='dpcc.LspServer.exe'`;
  const output = execFileSync(
    'powershell',
    ['-NoProfile', '-Command', `(Get-CimInstance Win32_Process -Filter "${filter}").ProcessId`],
    { encoding: 'utf8' },
  );
  return output
    .split(/\s+/)
    .filter((entry) => entry !== '')
    .map(Number);
}

async function waitFor<T>(what: string, seconds: number, look: () => T | undefined): Promise<T> {
  const started = Date.now();
  for (;;) {
    const found = look();
    if (found !== undefined) {
      return found;
    }
    assert.ok(Date.now() - started < seconds * 1000, `${what}: not within ${seconds} s`);
    await sleep(500);
  }
}

suite('dpcc when the server ends', () => {
  const shown: Shown[] = [];
  const window = vscode.window as unknown as Record<string, unknown>;
  const originals = { warning: window.showWarningMessage, error: window.showErrorMessage };
  let document: vscode.TextDocument;

  /// Ends the one server of this window and returns its process id.
  function endServer(): number {
    const pids = serverPids();
    assert.strictEqual(pids.length, 1, `expected one server of this window, found ${pids.join(', ')}`);
    process.kill(pids[0]);
    return pids[0];
  }

  /// Waits for a server with another process id than `ended` and for its first completion.
  async function nextServer(ended: number): Promise<number> {
    const pid = await waitFor('a new server process', 60, () => serverPids().find((entry) => entry !== ended));
    await waitForServer(document);
    return pid;
  }

  suiteSetup(async function () {
    this.timeout(180_000);
    const dpcc = vscode.extensions.getExtension('nrodear.dpcc');
    assert.ok(dpcc, 'extension nrodear.dpcc not loaded');
    assert.strictEqual(dpcc.isActive, false, 'dpcc is active before the message windows are replaced');
    const record =
      (kind: Shown['kind']) =>
      async (message: string, ...items: unknown[]): Promise<undefined> => {
        shown.push({ kind, message, items });
        return undefined;
      };
    window.showWarningMessage = record('warning');
    window.showErrorMessage = record('error');
    document = await openDemo();
  });

  suiteTeardown(() => {
    window.showWarningMessage = originals.warning;
    window.showErrorMessage = originals.error;
  });

  test('"Open Log" shows the log of the server of this window', async () => {
    const file = await vscode.commands.executeCommand<string | undefined>('dpcc.openLog');
    assert.ok(file, 'the command returned no file');
    console.log(`log: ${file}`);
    const match = /lsp-\d+-(\d+)\.log$/.exec(file);
    assert.ok(match, `unexpected name of the log: ${file}`);
    assert.deepStrictEqual(serverPids(), [Number(match[1])], 'the log is not that of the server of this window');
    assert.ok(fs.existsSync(file), 'the log does not exist');
    const active = vscode.window.activeTextEditor?.document.uri.fsPath;
    assert.strictEqual(active?.toLowerCase(), file.toLowerCase(), 'the log is not shown in the editor');
    await vscode.window.showTextDocument(document);
  });

  test('a server that ended is started again and answers', async function () {
    this.timeout(240_000);
    const ended = endServer();
    const pid = await nextServer(ended);
    console.log(`server ${ended} ended, server ${pid} answers`);
    const told = shown.filter((entry) => entry.message.includes('started again'));
    told.forEach((entry) => console.log(`${entry.kind}: ${entry.message} [${entry.items.join(' | ')}]`));
    assert.strictEqual(told.length, 1, 'not exactly one message about the new start');
    assert.strictEqual(told[0].kind, 'warning');
    assert.deepStrictEqual(told[0].items, ['Open Log']);
  });

  test('after the fifth end the server stays down until the command starts it', async function () {
    this.timeout(480_000);
    // The test before ended the server once.
    for (let end = 2; end <= 4; end++) {
      await nextServer(endServer());
    }
    assert.strictEqual(shown.filter((entry) => entry.message.includes('started again')).length, 4);
    assert.deepStrictEqual(shown.filter((entry) => entry.kind === 'error'), [], 'gave up before the fifth end');

    endServer();
    const last = await waitFor('the message that the server stays down', 60, () =>
      shown.find((entry) => entry.kind === 'error'),
    );
    console.log(`${last.kind}: ${last.message} [${last.items.join(' | ')}]`);
    assert.ok(last.message.includes('5 times within 3 minutes'), last.message);
    assert.deepStrictEqual(last.items, ['Restart Language Server', 'Open Log']);
    await sleep(3000);
    assert.deepStrictEqual(serverPids(), [], 'a server was started after the fifth end');
    const list = await complete(document, positionIn(document, body, 'FieldByName', 0));
    assert.deepStrictEqual(fromServer(list), [], 'completion answers without a server');

    await vscode.commands.executeCommand('dpcc.restartServer');
    await waitForServer(document);
    assert.strictEqual(serverPids().length, 1, 'the command did not start one server');
  });

  test('the server is started again four times within three minutes, not a fifth time', () => {
    const budget = new RestartBudget();
    assert.deepStrictEqual(
      [0, 1000, 2000, 3000, 4000].map((time) => budget.allow(time)),
      [true, true, true, true, false],
    );
    assert.strictEqual(budget.count, 5);
    assert.strictEqual(budget.minutes, 3);
    // Three minutes later the old ends no longer count.
    assert.strictEqual(budget.allow(4000 + 180_001), true);
    assert.strictEqual(budget.count, 1);
  });

  test('a failed write to a server that is gone does not shut the client down', () => {
    // The two errors seen when the write came before the close of the connection.
    assert.strictEqual(serverIsGone(Object.assign(new Error('write EPIPE'), { code: 'EPIPE' })), true);
    const destroyed = Object.assign(new Error('Cannot call write after a stream was destroyed'), {
      code: 'ERR_STREAM_DESTROYED',
    });
    assert.strictEqual(serverIsGone(destroyed), true);
    assert.strictEqual(serverIsGone(new Error('Header must provide a Content-Length property.')), false);
    assert.strictEqual(serverIsGone(undefined), false);
  });

  test('the log is found by process id, otherwise the one written last', () => {
    const root = fs.mkdtempSync(path.join(os.tmpdir(), 'dpcc-log-'));
    try {
      const folder = logFolder(root);
      assert.strictEqual(folder, path.join(root, 'Logs', 'LspServer'));
      assert.strictEqual(findLog(folder), undefined, 'a log in a folder that does not exist');
      fs.mkdirSync(folder, { recursive: true });
      assert.strictEqual(findLog(folder, 11), undefined, 'a log in an empty folder');
      const older = path.join(folder, 'lsp-20261213-11.log');
      const newer = path.join(folder, 'lsp-20261214-22.log');
      fs.writeFileSync(older, 'a');
      fs.writeFileSync(newer, 'b');
      fs.writeFileSync(path.join(folder, 'other.txt'), 'c');
      fs.utimesSync(older, new Date(2026, 11, 13), new Date(2026, 11, 13));
      fs.utimesSync(newer, new Date(2026, 11, 14), new Date(2026, 11, 14));
      assert.strictEqual(findLog(folder, 11), older);
      assert.strictEqual(findLog(folder, 22), newer);
      assert.strictEqual(findLog(folder), newer);
      assert.strictEqual(findLog(folder, 33), newer, 'no log of process 33: the one written last');
    } finally {
      fs.rmSync(root, { recursive: true, force: true });
    }
  });
});
