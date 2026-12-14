// Measurement, not a test: with DPCC_MEASURE_OUT=<file> it types a set of situations into the demo unit (in
// memory) and writes what VS Code receives for each completion entry as JSON. Without the variable it is skipped.

import * as fs from 'node:fs';
import * as vscode from 'vscode';
import { complete, fromServer, labelOf, openDemo, openUnit, revert, sleep, type } from './helpers';

const out = process.env.DPCC_MEASURE_OUT ?? '';

interface Situation {
  name: string;
  typed: string;
  trigger?: string;
  /// Entries whose label starts with one of these are always part of the report.
  watch?: string[];
}

const situations: Situation[] = [
  { name: 'dot', typed: '  Result := ADataSet.|', trigger: '.', watch: ['FieldByName', 'Str'] },
  { name: 'midword', typed: '  Result := ADataSet.FieldBy|Name(AFeld).AsString;', watch: ['FieldByName'] },
  { name: 'prefix', typed: '  Result := ADataSet.Fie|', watch: ['FieldByName'] },
  { name: 'postfix-if', typed: '  ADataSet.IsEmpty.if|', watch: ['if'] },
  { name: 'postfix-dot', typed: '  ADataSet.IsEmpty.|', trigger: '.', watch: ['if', 'not', 'ifa', 'fmt'] },
  { name: 'qualified', typed: '  Result := System.SysUtils.Fo|', watch: ['Format'] },
  { name: 'unit-hint', typed: '  Result := TStringLi|', watch: ['TStringList'] },
  { name: 'string-quote', typed: "  Result := ADataSet.FieldByName('|", trigger: "'" },
  { name: 'string-typed', typed: "  Result := ADataSet.FieldByName('|" },
  { name: 'call', typed: '  Result := Forma|', watch: ['Format'] },
  { name: 'empty', typed: '  |' },
  { name: 'directive', typed: '  {$|', trigger: '$' },
  { name: 'directive-if', typed: '  {$IF|', watch: ['IF'] },
  { name: 'keyword', typed: '  fo|', watch: ['for'] },
  { name: 'try', typed: '  tr|', watch: ['try'] },
];

function rangeOf(range: vscode.CompletionItem['range']): unknown {
  const flat = (value: vscode.Range): string =>
    `${value.start.line}:${value.start.character}-${value.end.line}:${value.end.character}`;
  if (range === undefined) {
    return undefined;
  }
  if (range instanceof vscode.Range) {
    return flat(range);
  }
  return { inserting: flat(range.inserting), replacing: flat(range.replacing) };
}

function describe(item: vscode.CompletionItem): Record<string, unknown> {
  const snippet = item.insertText instanceof vscode.SnippetString;
  return {
    label: item.label,
    kind: item.kind === undefined ? undefined : vscode.CompletionItemKind[item.kind],
    detail: item.detail,
    filterText: item.filterText,
    sortText: item.sortText,
    insertText: item.insertText instanceof vscode.SnippetString ? item.insertText.value : item.insertText,
    snippet,
    range: rangeOf(item.range),
    additionalTextEdits: item.additionalTextEdits?.map((edit) => edit.newText),
    command: item.command?.command,
    preselect: item.preselect,
    tags: item.tags,
  };
}

(out === '' ? suite.skip : suite)('dpcc measurement', () => {
  let document: vscode.TextDocument;
  const report: Record<string, unknown> = {};

  suiteSetup(async function () {
    this.timeout(180_000);
    document = await openDemo();
  });

  suiteTeardown(async () => {
    await revert(document);
    fs.writeFileSync(out, JSON.stringify(report, undefined, 1), 'utf8');
    console.log(`measurement written to ${out}`);
  });

  for (const situation of situations) {
    test(situation.name, async () => {
      const position = await type(document, situation.typed);
      const started = Date.now();
      const list = await complete(document, position, situation.trigger);
      const items = fromServer(list);
      const watched = items.filter((item) =>
        (situation.watch ?? []).some((prefix) => labelOf(item).toLowerCase().startsWith(prefix.toLowerCase())),
      );
      const snippets = items.filter((item) => item.insertText instanceof vscode.SnippetString);
      report[situation.name] = {
        typed: situation.typed,
        trigger: situation.trigger,
        cursor: `${position.line}:${position.character}`,
        milliseconds: Date.now() - started,
        isIncomplete: list.isIncomplete === true,
        total: list.items.length,
        fromServer: items.length,
        snippets: snippets.length,
        first: items.slice(0, 6).map(describe),
        watched: watched.slice(0, 6).map(describe),
        snippetSamples: snippets.slice(0, 40).map((item) => (item.insertText as vscode.SnippetString).value),
      };
      console.log(`${situation.name}: ${items.length} entries, incomplete ${list.isIncomplete === true}`);
    });
  }
  // Real typing: VS Code decides itself when it asks. With the trace switched on, the output channel "dpcc"
  // (a log file below the user data folder of the test instance) shows every request and answer.
  test('typing', async function () {
    this.timeout(90_000);
    const configuration = vscode.workspace.getConfiguration();
    await configuration.update('dpcc.trace.server', 'verbose', vscode.ConfigurationTarget.Global);
    await sleep(1000);
    try {
      let position = await type(document, '  |');
      let editor = await vscode.window.showTextDocument(document);
      editor.selection = new vscode.Selection(position, position);
      for (const key of ['T', 'r', 'y', 'S', 't']) {
        await vscode.commands.executeCommand('type', { text: key });
        await sleep(1500);
      }
      await vscode.commands.executeCommand('hideSuggestWidget');

      const daten = await openUnit('uDpccDaten.pas');
      position = await type(daten, '  Zeile := qryKunden.FieldByName(|', "Zeile := qryKunden.FieldByName('NAME')");
      editor = await vscode.window.showTextDocument(daten);
      editor.selection = new vscode.Selection(position, position);
      for (const key of ["'", 'N', 'A', "'"]) {
        await vscode.commands.executeCommand('type', { text: key });
        await sleep(1500);
      }
      await vscode.commands.executeCommand('hideSuggestWidget');
      report['typing'] = { line: daten.lineAt(position.line).text };
      await revert(daten);
    } finally {
      await configuration.update('dpcc.trace.server', undefined, vscode.ConfigurationTarget.Global);
    }
  });
});
