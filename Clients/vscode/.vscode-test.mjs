// Integration tests: an own copy of VS Code with an own profile, once per workspace.
// - demo: examples/DpccDemo (completion, hover, definition and more; the measurement);
// - one-folder and two-folders: test/workspaces, the settings dpcc.projectFile, dpcc.delphiVersion and
//   dpcc.rtlSourcePath;
// - coexistence: the demo again, with an empty stand-in for the extension OmniPascal loaded next to dpcc;
// - restart: the demo again; the test ends the server process several times;
// - select-project: a copy of test/workspaces/TwoProjects, because the command under test writes the settings of
//   the folder;
// - with-pascal: the demo again, next to the extension Pascal (alefragnani.pascal), which is installed from the
//   Marketplace into .vscode-test/extensions. The other runs disable installed extensions.
// One of them alone: npx vscode-test --label <name>.
import { defineConfig } from '@vscode/test-cli';
import * as fs from 'node:fs';
import * as path from 'node:path';
import { fileURLToPath } from 'node:url';

// The measurement (DPCC_MEASURE_OUT) reads the protocol trace, which needs the log level Trace of the extension.
const measuring = (process.env.DPCC_MEASURE_OUT ?? '') !== '';

// Fresh copy for select-project, made each time this file is read.
const root = path.dirname(fileURLToPath(import.meta.url));
const selectWorkspace = path.join(root, '.vscode-test', 'workspaces', 'SelectProject');
fs.rmSync(selectWorkspace, { recursive: true, force: true });
fs.cpSync(path.join(root, 'test', 'workspaces', 'TwoProjects'), selectWorkspace, { recursive: true });

const mocha = {
  ui: 'tdd',
  timeout: 60000,
};

export default defineConfig([
  {
    label: 'demo',
    files: 'out/test/*.test.js',
    workspaceFolder: '../../examples/DpccDemo',
    launchArgs: measuring ? ['--disable-extensions', '--log=nrodear.dpcc:trace'] : ['--disable-extensions'],
    mocha,
  },
  {
    label: 'one-folder',
    files: 'out/test/settings/oneFolder.test.js',
    workspaceFolder: 'test/workspaces/TwoProjects',
    launchArgs: ['--disable-extensions'],
    mocha,
  },
  {
    label: 'two-folders',
    files: 'out/test/settings/twoFolders.test.js',
    workspaceFolder: 'test/workspaces/two-folders.code-workspace',
    launchArgs: ['--disable-extensions'],
    mocha,
  },
  {
    label: 'coexistence',
    files: 'out/test/coexistence/*.test.js',
    extensionDevelopmentPath: ['.', 'test/fixtures/omnipascal'],
    workspaceFolder: '../../examples/DpccDemo',
    launchArgs: ['--disable-extensions'],
    mocha,
  },
  {
    label: 'restart',
    files: 'out/test/restart/*.test.js',
    workspaceFolder: '../../examples/DpccDemo',
    launchArgs: ['--disable-extensions'],
    mocha,
  },
  {
    label: 'select-project',
    files: 'out/test/select/*.test.js',
    workspaceFolder: selectWorkspace,
    launchArgs: ['--disable-extensions'],
    mocha,
  },
  {
    label: 'with-pascal',
    files: 'out/test/pascal/*.test.js',
    workspaceFolder: '../../examples/DpccDemo',
    installExtensions: ['alefragnani.pascal'],
    env: { DPCC_TEST_PASCAL: '1' },
    mocha,
  },
]);
