// Runs inside VS Code against test/workspaces/two-folders.code-workspace: the folders TwoProjects and Loose. The
// workspace sets dpcc.delphiVersion "12" and dpcc.rtlSourcePath; TwoProjects sets both to an empty text and chooses
// ProjB.dproj with dpcc.projectFile. With several folders projectFile reaches the server only per folder (by
// workspace/configuration), and an empty text must not hide the value of the workspace. The server does not wait for
// the answer, so it may load ProjA.dproj first; but it holds back its question which project to take until the
// answer is there, and the answer names the project: no question, no warning.

import * as assert from 'node:assert';
import * as path from 'node:path';
import { startWith } from '../helpers';
import { lastLoad, lastSettings, loadedProjects, ServerLog } from './serverLog';

suite('dpcc settings in two folders', () => {
  let lines: string[];

  suiteSetup(async function () {
    this.timeout(180_000);
    await startWith('uProjB.pas');
    const log = await ServerLog.find();
    console.log(`protocol: ${path.basename(log.file)}`);
    lines = await log.settled(2);
  });

  test('projectFile of one folder arrives by workspace/configuration', () => {
    const loaded = loadedProjects(lines, 'TwoProjects');
    loaded.forEach((line) => console.log(`loaded: ${line.slice(24, 160)}`));
    lines
      .filter((line) => line.includes('Projektdateien in'))
      .forEach((line) => console.log(`before the answer: ${line.slice(24, 220)}`));
    assert.ok(loaded.length > 0, 'no project loaded');
    assert.ok(loaded[loaded.length - 1].includes('\\ProjB.dproj'), 'ProjB.dproj is not the last project loaded');
  });

  test('the server waits for the answer and then neither asks nor warns which project to take', () => {
    lines
      .filter((line) => line.includes('Rückfrage'))
      .forEach((line) => console.log(`question: ${line.slice(24, 220)}`));
    const asked = lines.filter(
      (line) =>
        line.includes('Rückfrage an den Client') ||
        line.includes('Rückfrage jetzt') ||
        line.includes('die erste nach dem Alphabet'),
    );
    assert.deepStrictEqual(asked, [], 'the server asked or warned although the answer names the project');
  });

  test('an empty folder setting leaves the value of the workspace in force', () => {
    const settings = lastSettings(lines, 'TwoProjects');
    console.log(`settings: ${settings?.slice(24)}`);
    assert.ok(settings?.includes('Delphi 23.0,'), 'delphiVersion "12" of the workspace is hidden');
    const load = lastLoad(lines, 'TwoProjects');
    assert.ok(
      load.some((line) => line.includes('TwoProjects: rtlSourcePath gilt nur ohne Delphi-Installation')),
      'rtlSourcePath of the workspace is hidden',
    );
  });

  test('a folder without own settings takes the values of the workspace', () => {
    const settings = lastSettings(lines, 'Loose');
    console.log(`settings: ${settings?.slice(24)}`);
    assert.ok(settings?.includes('Delphi 23.0,'), 'delphiVersion "12" of the workspace missing');
  });
});
