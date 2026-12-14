// Runs inside VS Code against examples/DpccDemo with a second extension loaded: test/fixtures/omnipascal, an empty
// stand-in that only carries the identifier of OmniPascal. dpcc must name it once in a message and leave the
// extension that is not there (DelphiLSP) out. The message window is replaced before the extension starts.

import * as assert from 'node:assert';
import * as vscode from 'vscode';
import { hiddenIds, hiddenKey, hide, newlyFound, rivals, searchCommand, type Memory } from '../../src/coexistence';
import { sleep, startWith } from '../helpers';

class FakeMemory implements Memory {
  private readonly values = new Map<string, unknown>();

  get<T>(key: string, defaultValue: T): T {
    return this.values.has(key) ? (this.values.get(key) as T) : defaultValue;
  }

  async update(key: string, value: unknown): Promise<void> {
    this.values.set(key, value);
  }
}

suite('dpcc next to another Delphi extension', () => {
  const shown: { message: string; items: unknown[] }[] = [];
  const original = vscode.window.showWarningMessage;

  suiteSetup(async function () {
    this.timeout(180_000);
    const dpcc = vscode.extensions.getExtension('nrodear.dpcc');
    assert.ok(dpcc, 'extension nrodear.dpcc not loaded');
    assert.strictEqual(dpcc.isActive, false, 'dpcc is active before the message window is replaced');
    const record = async (message: string, ...items: unknown[]): Promise<undefined> => {
      shown.push({ message, items });
      return undefined;
    };
    (vscode.window as { showWarningMessage: unknown }).showWarningMessage = record;
    await startWith('uDpccRoutinen.pas');
    // The message is sent while the extension starts; the short wait covers a later, second one.
    await sleep(2000);
  });

  suiteTeardown(() => {
    (vscode.window as { showWarningMessage: unknown }).showWarningMessage = original;
  });

  test('the stand-in is loaded and DelphiLSP is not', () => {
    assert.ok(vscode.extensions.getExtension('Wosi.omnipascal'), 'stand-in Wosi.omnipascal not loaded');
    assert.strictEqual(vscode.extensions.getExtension('EmbarcaderoTechnologies.delphilsp'), undefined);
  });

  test('one message names OmniPascal and offers both buttons', () => {
    shown.forEach((entry) => console.log(`message: ${entry.message} [${entry.items.join(' | ')}]`));
    const naming = shown.filter((entry) => entry.message.includes('OmniPascal'));
    assert.strictEqual(naming.length, 1, 'not exactly one message about OmniPascal');
    assert.deepStrictEqual(naming[0].items, ['Show Extension', "Don't Show Again"]);
    assert.deepStrictEqual(
      shown.filter((entry) => entry.message.includes('DelphiLSP')),
      [],
      'a message about DelphiLSP, which is not loaded',
    );
  });

  test('the command behind "Show Extension" exists', async () => {
    const commands = await vscode.commands.getCommands(true);
    assert.ok(commands.includes(searchCommand), `${searchCommand} is no command of VS Code`);
  });

  test('an extension is named once and again after it was gone', () => {
    const told = new Set<string>();
    const [delphiLsp, omniPascal] = rivals;
    assert.deepStrictEqual(newlyFound([omniPascal], told), [omniPascal]);
    assert.deepStrictEqual(newlyFound([omniPascal], told), []);
    assert.deepStrictEqual(newlyFound([omniPascal, delphiLsp], told), [delphiLsp]);
    assert.deepStrictEqual(newlyFound([delphiLsp], told), []);
    assert.deepStrictEqual(newlyFound([delphiLsp, omniPascal], told), [omniPascal]);
  });

  test('"Don\'t Show Again" is remembered per extension', async () => {
    const memory = new FakeMemory();
    assert.deepStrictEqual(hiddenIds(memory), []);
    await hide(memory, 'Wosi.omnipascal');
    await hide(memory, 'Wosi.omnipascal');
    assert.deepStrictEqual(hiddenIds(memory), ['Wosi.omnipascal']);
    await memory.update(hiddenKey, 'no list');
    assert.deepStrictEqual(hiddenIds(memory), []);
  });
});
