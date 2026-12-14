// Runs inside VS Code against examples/DpccDemo with the extension Pascal (alefragnani.pascal) installed and enabled
// next to dpcc. That extension colours Pascal files and brings its own language "pascal"; dpcc answers for it too.
// Nothing may appear twice: one entry per member, one hover, one jump target, one tree of symbols.

import * as assert from 'node:assert';
import * as vscode from 'vscode';
import { body, complete, fromServer, labelOf, openDemo, openUnit, positionIn, sleep } from '../helpers';
import { ServerLog } from '../settings/serverLog';

/// Values that occur more than once.
function repeated(values: string[]): string[] {
  const seen = new Set<string>();
  const twice = new Set<string>();
  for (const value of values) {
    (seen.has(value) ? twice : seen).add(value);
  }
  return [...twice];
}

suite('dpcc next to the extension Pascal', () => {
  let document: vscode.TextDocument;

  suiteSetup(async function () {
    this.timeout(180_000);
    document = await openDemo();
  });

  test('both extensions run', async () => {
    const pascal = vscode.extensions.getExtension('alefragnani.pascal');
    assert.ok(pascal, 'alefragnani.pascal is not installed');
    // It starts when VS Code has finished starting.
    for (let waited = 0; !pascal.isActive && waited < 30; waited++) {
      await sleep(1000);
    }
    console.log(`Pascal ${pascal.packageJSON.version}, active ${pascal.isActive}; unit is "${document.languageId}"`);
    assert.strictEqual(pascal.isActive, true, 'alefragnani.pascal did not start');
    assert.strictEqual(vscode.extensions.getExtension('nrodear.dpcc')?.isActive, true);
  });

  test('completion lists each member once', async () => {
    const items = fromServer(await complete(document, positionIn(document, body, 'FieldByName', 0)));
    const keys = items.map((item) => `${labelOf(item)} / ${item.kind} / ${JSON.stringify(item.label)}`);
    const twice = repeated(keys);
    console.log(`completion: ${items.length} entries, ${twice.length} repeated`);
    assert.ok(items.some((item) => labelOf(item) === 'FieldByName'), 'FieldByName missing');
    assert.deepStrictEqual(twice, []);
  });

  test('one hover', async () => {
    const hovers = await vscode.commands.executeCommand<vscode.Hover[]>(
      'vscode.executeHoverProvider',
      document.uri,
      positionIn(document, body, 'FieldByName', 3),
    );
    console.log(`hovers: ${hovers.length}`);
    assert.strictEqual(hovers.length, 1);
  });

  test('one jump target', async () => {
    const targets = await vscode.commands.executeCommand<(vscode.Location | vscode.LocationLink)[]>(
      'vscode.executeDefinitionProvider',
      document.uri,
      positionIn(document, 'implementation', 'GetStr', 2),
    );
    console.log(`definitions: ${targets.length}`);
    assert.strictEqual(targets.length, 1);
  });

  test('one tree of symbols', async () => {
    const symbols = await vscode.commands.executeCommand<vscode.DocumentSymbol[]>(
      'vscode.executeDocumentSymbolProvider',
      document.uri,
    );
    assert.ok(symbols !== undefined && symbols.length > 0, 'no symbols');
    const roots = symbols.map((symbol) => `${symbol.name} / ${symbol.kind} / ${symbol.range.start.line}`);
    console.log(`symbols: ${symbols.map((symbol) => symbol.name).join(' | ')}`);
    assert.deepStrictEqual(repeated(roots), []);
  });

  test('a form file, which Pascal calls a Pascal document, does not disturb the server', async () => {
    const log = await ServerLog.find();
    const errorsBefore = log.lines().filter((line) => line.includes('[ERROR]')).length;
    const form = await openUnit('uDpccDaten.dfm');
    console.log(`form is "${form.languageId}"`);
    await sleep(2000);
    await vscode.window.showTextDocument(document);
    const items = fromServer(await complete(document, positionIn(document, body, 'FieldByName', 0)));
    assert.ok(items.some((item) => labelOf(item) === 'FieldByName'), 'no completion after the form was opened');
    const lines = log.lines();
    const aboutForm = lines.filter((line) => line.toLowerCase().includes('.dfm'));
    aboutForm.forEach((line) => console.log(`log: ${line.slice(24, 220)}`));
    const errors = lines.filter((line) => line.includes('[ERROR]')).length;
    assert.strictEqual(errors, errorsBefore, 'the server logged an error');
  });
});
