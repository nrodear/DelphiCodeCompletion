// Runs inside VS Code against examples/DpccDemo and looks at the order of the list the way the user sees it:
// it opens the list, accepts the entry on top and reads the line. VS Code ranks the entries itself by how well the
// typed word fits the filter text of each entry, and only entries that fit equally well keep the order of the server.
// So an entry that begins with the typed word must not end up below entries that only contain it.

import * as assert from 'node:assert';
import * as vscode from 'vscode';
import { openDemo, revert, sleep, type } from './helpers';

suite('dpcc order of the list in VS Code', () => {
  let document: vscode.TextDocument;

  suiteSetup(async function () {
    this.timeout(180_000);
    document = await openDemo();
  });

  /// Types `typed` ("|" marks the cursor), opens the list, accepts the entry on top and returns the line.
  /// `mayStay`: the entry on top may be the text that is already there, so the line need not change.
  async function acceptTop(typed: string, mayStay = false): Promise<string> {
    const position = await type(document, typed);
    const before = document.lineAt(position.line).text;
    try {
      const editor = await vscode.window.showTextDocument(document);
      editor.selection = new vscode.Selection(position, position);
      await vscode.commands.executeCommand('editor.action.triggerSuggest');
      // The list fills a moment after the command; accepting does nothing until it shows.
      const tries = mayStay ? 15 : 50;
      for (let waited = 0; waited < tries && document.lineAt(position.line).text === before; waited++) {
        await sleep(200);
        await vscode.commands.executeCommand('acceptSelectedSuggestion');
      }
      const after = document.lineAt(position.line).text;
      console.log(`${typed.trim()}  ->  ${after.trim()}`);
      assert.ok(mayStay || after !== before, 'no entry was accepted');
      return after;
    } finally {
      await vscode.commands.executeCommand('hideSuggestWidget');
      await revert(document);
    }
  }

  test('the beginning of a name puts that name on top, not names that only contain it', async () => {
    assert.match(await acceptTop('  Result := Lower|'), /^ {2}Result := LowerCase\b/);
  });

  test('the same with the cursor inside the word', async () => {
    assert.match(await acceptTop('  Result := LowerC|ase(AFeld);'), /^ {2}Result := LowerCase/);
  });

  test('the same typed in lower case', async () => {
    assert.match(await acceptTop('  Result := lowerc|'), /^ {2}Result := LowerCase\b/);
  });

  test('the whole name stays on top', async () => {
    assert.match(await acceptTop('  Result := LowerCase|', true), /^ {2}Result := LowerCase\b/);
  });

  test('a name that only contains the typed word is still offered', async () => {
    assert.match(await acceptTop('  Result := ADataSet.ByName|'), /^ {2}Result := ADataSet\.\w+ByName\b/);
  });
});
