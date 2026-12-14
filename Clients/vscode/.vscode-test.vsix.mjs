// Tests of the two packages that "npm run package" builds. tools/install-vsix.mjs installs each into an own, empty
// folder of extensions of the test copy of VS Code, and dpcc is loaded from there instead of from this source folder.
// - vsix-win32-x64: the package with the server; the setting dpcc.server.path stays empty;
// - vsix-universal: the package without a server; the setting names the server of this repository.
// Call: npm run package, then npm run test:vsix (it installs first).
import { defineConfig } from '@vscode/test-cli';
import { extensionsFolder, packages } from './tools/install-vsix.mjs';

function configuration(label, env) {
  const extensions = extensionsFolder(label);
  return {
    label,
    files: 'out/test/vsix/*.test.js',
    // Not dpcc: with dpcc as development extension VS Code would load the source folder.
    extensionDevelopmentPath: 'test/fixtures/host',
    workspaceFolder: '../../examples/DpccDemo',
    launchArgs: [`--extensions-dir=${extensions}`],
    env: { ...env, DPCC_TEST_EXTENSIONS: extensions },
    mocha: { ui: 'tdd', timeout: 60000 },
  };
}

const [withServer, withoutServer] = Object.keys(packages);

export default defineConfig([
  configuration(withServer, { DPCC_TEST_SHIPPED: '1' }),
  configuration(withoutServer, { DPCC_TEST_SHIPPED: '' }),
]);
