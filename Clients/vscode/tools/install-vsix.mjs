// Installs the two packages that "npm run package" built, each into an own, empty folder of extensions below
// .vscode-test, with the test copy of VS Code. The tests in .vscode-test.vsix.mjs then load dpcc from there.
// Nothing of this touches the VS Code of the user. Called by npm run test:vsix.

import electron from '@vscode/test-electron';
import { spawnSync } from 'node:child_process';
import * as fs from 'node:fs';
import * as path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const version = JSON.parse(fs.readFileSync(path.join(root, 'package.json'), 'utf8')).version;
const output = path.resolve(root, '..', '..', 'installer', 'Output');
const cache = path.join(root, '.vscode-test');

/// Label of the test configuration, which is also the name of the folder of extensions, and the package for it.
export const packages = {
  'vsix-win32-x64': `dpcc.VSCode-${version}-win32-x64.vsix`,
  'vsix-universal': `dpcc.VSCode-${version}.vsix`,
};

export function extensionsFolder(label) {
  return path.join(cache, label);
}

async function install() {
  process.chdir(root);
  const program = await electron.downloadAndUnzipVSCode();
  const cli = electron.resolveCliPathFromVSCodeExecutablePath(program);
  for (const [label, file] of Object.entries(packages)) {
    const vsix = path.join(output, file);
    if (!fs.existsSync(vsix)) {
      throw new Error(`${vsix} not found; run "npm run package" first`);
    }
    // Start from an empty folder, so the package under test is the one that was just built.
    const extensions = extensionsFolder(label);
    fs.rmSync(extensions, { recursive: true, force: true });
    const args = [
      `--extensions-dir=${extensions}`,
      `--user-data-dir=${path.join(cache, 'user-data')}`,
      '--install-extension',
      vsix,
    ];
    // The command line of VS Code is a .cmd file under Windows, which needs the shell.
    const result = spawnSync(`"${cli}"`, args.map((arg) => `"${arg}"`), { shell: true, encoding: 'utf8' });
    const installed = fs.existsSync(extensions) ? fs.readdirSync(extensions) : [];
    if (result.status !== 0 || !installed.some((name) => name.startsWith('nrodear.dpcc-'))) {
      throw new Error(`${file} was not installed into ${extensions}: ${result.stdout}${result.stderr}`);
    }
    console.log(`install: ${file} -> ${path.join(extensions, installed.find((name) => name.startsWith('nrodear.')))}`);
  }
}

if (process.argv[1] !== undefined && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  await install();
}
