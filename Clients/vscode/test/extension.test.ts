// Runs inside VS Code against examples/DpccDemo: the extension starts the server, and completion, hover,
// definition, signature help and document symbols answer for uDpccRoutinen.pas.
// Where the server comes from: see helpers.ts.

import * as assert from 'node:assert';
import * as vscode from 'vscode';
import { body, complete, fromServer, labelOf, openDemo, openUnit, positionIn, revert, type } from './helpers';

suite('dpcc in VS Code', () => {
  let document: vscode.TextDocument;

  suiteSetup(async function () {
    this.timeout(180_000);
    document = await openDemo();
  });

  test('completion after the dot lists members of TDataSet', async () => {
    const position = positionIn(document, body, 'FieldByName', 0);
    const list = await complete(document, position);
    const items = fromServer(list);
    const labels = items.map(labelOf);
    console.log(`completion: ${items.length} items, incomplete ${list.isIncomplete === true}`);
    console.log(`first: ${labels.slice(0, 8).join(' | ')}`);
    assert.ok(labels.some((label) => label.startsWith('FieldByName')), 'FieldByName missing');
    assert.ok(labels.some((label) => label.startsWith('FindField')), 'FindField missing');
  });

  test('hover shows the routine', async () => {
    const position = positionIn(document, body, 'FieldByName', 3);
    const hovers = await vscode.commands.executeCommand<vscode.Hover[]>(
      'vscode.executeHoverProvider',
      document.uri,
      position,
    );
    const text = hovers
      .flatMap((hover) => hover.contents)
      .map((content) => (typeof content === 'string' ? content : content.value))
      .join('\n');
    console.log(`hover: ${text.slice(0, 200).replace(/\s+/g, ' ')}`);
    assert.ok(text.includes('FieldByName'), 'hover without FieldByName');
  });

  test('definition jumps to the declaration in the same file', async () => {
    const position = positionIn(document, 'implementation', 'GetStr', 2);
    const targets = await vscode.commands.executeCommand<(vscode.Location | vscode.LocationLink)[]>(
      'vscode.executeDefinitionProvider',
      document.uri,
      position,
    );
    assert.ok(targets.length > 0, 'no definition');
    const first = targets[0];
    const uri = 'targetUri' in first ? first.targetUri : first.uri;
    const range = 'targetUri' in first ? first.targetRange : first.range;
    console.log(`definition: ${uri.toString()} line ${range.start.line}`);
    assert.strictEqual(uri.toString(), document.uri.toString());
    assert.strictEqual(range.start.line, positionIn(document, 'function GetStr', 'GetStr', 0).line);
  });

  test('signature help marks the parameter', async () => {
    const position = positionIn(document, body, 'AFeld', 0);
    const help = await vscode.commands.executeCommand<vscode.SignatureHelp>(
      'vscode.executeSignatureHelpProvider',
      document.uri,
      position,
      '(',
    );
    assert.ok(help !== undefined && help.signatures.length > 0, 'no signature');
    const signature = help.signatures[help.activeSignature];
    console.log(`signature: ${signature.label} / ${JSON.stringify(signature.parameters.map((p) => p.label))}`);
    assert.ok(signature.label.includes('FieldByName'), 'signature without FieldByName');
    assert.strictEqual(signature.parameters.length, 1);
  });

  test('document symbols come as a tree', async () => {
    const symbols = await vscode.commands.executeCommand<vscode.DocumentSymbol[]>(
      'vscode.executeDocumentSymbolProvider',
      document.uri,
    );
    assert.ok(symbols !== undefined && symbols.length > 0, 'no symbols');
    console.log(`symbols: ${symbols.map((symbol) => `${symbol.name} (${symbol.children.length})`).join(' | ')}`);
    assert.ok(Array.isArray(symbols[0].children), 'symbols are not hierarchical');
  });
  test('entries carry label details', async () => {
    const position = positionIn(document, body, 'FieldByName', 0);
    const items = fromServer(await complete(document, position));
    const entry = items.find((item) => labelOf(item) === 'FieldByName');
    assert.ok(entry !== undefined && typeof entry.label !== 'string', 'FieldByName without label details');
    console.log(`label details: ${JSON.stringify(entry.label)}`);
    assert.strictEqual(entry.label.detail, '(…)');
    assert.strictEqual(entry.label.description, 'TField');
  });

  test('an entry from another unit names the unit, and its edit offers insert and replace', async () => {
    const position = await type(document, '  Result := TStringLi|st;');
    const items = fromServer(await complete(document, position));
    const entry = items.find((item) => labelOf(item) === 'TStringList');
    assert.ok(entry !== undefined && typeof entry.label !== 'string', 'TStringList without label details');
    console.log(`unit entry: ${JSON.stringify(entry.label)} / ${JSON.stringify(entry.range)}`);
    assert.strictEqual(entry.label.description, '+ System.Classes');
    assert.ok(entry.range !== undefined && !(entry.range instanceof vscode.Range), 'one range only');
    assert.strictEqual(entry.range.inserting.end.character, position.character);
    assert.strictEqual(entry.range.replacing.end.character, position.character + 2);
    await revert(document);
  });

  test('the quote lists field names, and nothing behind a closed string', async () => {
    const daten = await openUnit('uDpccDaten.pas');
    const anchor = "Zeile := qryKunden.FieldByName('NAME')";
    try {
      let position = await type(daten, "  Zeile := qryKunden.FieldByName('|", anchor);
      let list = await complete(daten, position, "'");
      console.log(`after the opening quote: ${list.items.map(labelOf).slice(0, 8).join(' | ')}`);
      assert.ok(list.items.some((item) => labelOf(item) === 'NAME'), 'field NAME missing');
      position = await type(daten, "  Zeile := qryKunden.FieldByName('NAME'|", anchor);
      list = await complete(daten, position, "'");
      console.log(`after the closing quote: ${fromServer(list).length} entries`);
      assert.strictEqual(fromServer(list).length, 0);
    } finally {
      await revert(daten);
    }
  });

  test('a postfix snippet keeps the dollar of its expression', async () => {
    const position = await type(document, "  ADataSet.FieldByName('A$B').IsNull.if|");
    const items = fromServer(await complete(document, position));
    const entry = items.find((item) => labelOf(item) === 'if' && item.insertText instanceof vscode.SnippetString);
    assert.ok(entry !== undefined, `no postfix entry: ${items.map(labelOf).join(' | ')}`);
    const snippet = entry.insertText as vscode.SnippetString;
    console.log(`snippet: ${JSON.stringify(snippet.value)}`);
    const range = entry.range instanceof vscode.Range ? entry.range : entry.range?.replacing;
    assert.ok(range !== undefined, 'postfix entry without range');
    try {
      const editor = await vscode.window.showTextDocument(document);
      assert.ok(await editor.insertSnippet(snippet, range), 'snippet not inserted');
      assert.strictEqual(document.lineAt(position.line).text, "  if ADataSet.FieldByName('A$B').IsNull then");
    } finally {
      await revert(document);
    }
  });
  test('a cut list is marked incomplete and is complete once the word narrows it', async () => {
    try {
      let position = await type(document, '  |');
      let list = await complete(document, position);
      console.log(`empty word: ${fromServer(list).length} entries, incomplete ${list.isIncomplete === true}`);
      assert.strictEqual(list.isIncomplete, true);
      assert.strictEqual(fromServer(list).length, 1000);
      position = await type(document, '  TryS|');
      list = await complete(document, position);
      console.log(`TryS: ${fromServer(list).length} entries, incomplete ${list.isIncomplete === true}`);
      assert.notStrictEqual(list.isIncomplete, true);
      assert.ok(fromServer(list).some((item) => labelOf(item) === 'TryStrToInt'), 'TryStrToInt missing');
    } finally {
      await revert(document);
    }
  });
});
