// Runs inside VS Code against test/workspaces/TwoProjects: two projects in one folder, and the settings of the folder
// choose the second (dpcc.projectFile). The value goes with initializationOptions, so the server takes it with its
// first load, before it asks for the settings with workspace/configuration: ProjA.dproj is never loaded, and the
// server neither asks which project to take nor warns about several.

import * as assert from 'node:assert';
import * as path from 'node:path';
import { startWith } from '../helpers';
import { loadedProjects, ServerLog } from './serverLog';

suite('dpcc settings in one folder', () => {
  let lines: string[];

  suiteSetup(async function () {
    this.timeout(180_000);
    await startWith('uProjB.pas');
    const log = await ServerLog.find();
    console.log(`protocol: ${path.basename(log.file)}`);
    lines = await log.settled(1);
  });

  test('projectFile arrives with initializationOptions and chooses the second of two projects', () => {
    const loaded = loadedProjects(lines, 'TwoProjects');
    loaded.forEach((line) => console.log(`loaded: ${line.slice(24, 160)}`));
    assert.ok(loaded.length > 0, 'no project loaded');
    assert.ok(loaded[0].includes('\\ProjB.dproj'), 'the first load is not ProjB.dproj');
    assert.deepStrictEqual(
      loaded.filter((line) => line.includes('\\ProjA.dproj')),
      [],
      'ProjA.dproj was loaded',
    );
    const taken = lines.findIndex((line) => line.includes('Projekt aus projectFile') && line.includes('ProjB.dproj'));
    const asked = lines.findIndex((line) => line.includes('workspace/configuration an den Client (initialized)'));
    assert.ok(taken >= 0, 'projectFile not taken');
    assert.ok(asked < 0 || taken < asked, 'projectFile was taken only from workspace/configuration');
  });

  test('the server neither asks nor warns which project to take', () => {
    const asking = lines.filter((line) => line.includes('Rückfrage') || line.includes('Projektdateien in'));
    asking.forEach((line) => console.log(`asked: ${line.slice(24, 220)}`));
    assert.deepStrictEqual(asking, [], 'the server asked or chose among several projects');
  });
});
