// Builds the two packages of the extension into installer/Output of the repository:
//   dpcc.VSCode-<version>-win32-x64.vsix  for Windows on x64, with server/dpcc.LspServer.exe (64 bit);
//   dpcc.VSCode-<version>.vsix            for everything else, without a server: the user enters the path to a
//                                         server in the setting dpcc.server.path.
// The server is taken from the variable DPCC_PACKAGE_SERVER or from Output/Win64/Debug/Bin of the repository.
// The licence of the repository goes into both packages. Call: npm run package

import { execFileSync } from 'node:child_process';
import * as fs from 'node:fs';
import * as os from 'node:os';
import * as path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const repository = path.resolve(root, '..', '..');
const output = path.join(repository, 'installer', 'Output');
const version = JSON.parse(fs.readFileSync(path.join(root, 'package.json'), 'utf8')).version;
const serverName = 'dpcc.LspServer.exe';
const shipped = path.join(root, 'server', serverName);

function fail(message) {
  console.error(`package: ${message}`);
  process.exit(1);
}

/// Machine of a Windows program: 0x8664 is x64, 0x14c is 32 bit.
function machineOf(file) {
  const header = Buffer.alloc(4096);
  const handle = fs.openSync(file, 'r');
  try {
    fs.readSync(handle, header, 0, header.length, 0);
  } finally {
    fs.closeSync(handle);
  }
  const start = header.readUInt32LE(0x3c);
  if (header.toString('latin1', 0, 2) !== 'MZ' || header.toString('latin1', start, start + 2) !== 'PE') {
    fail(`${file} is no Windows program`);
  }
  return header.readUInt16LE(start + 4);
}

function vsce(...args) {
  const bin = path.join(root, 'node_modules', '@vscode', 'vsce', 'vsce');
  execFileSync(process.execPath, [bin, 'package', '--no-dependencies', ...args], { cwd: root, stdio: 'inherit' });
}

/// Names of the files in a package. A package is a zip archive; tar.exe of Windows lists it.
function filesIn(file) {
  const tar = path.join(process.env.SystemRoot ?? 'C:\\Windows', 'System32', 'tar.exe');
  return execFileSync(tar, ['-tf', file], { encoding: 'utf8' })
    .split(/\r?\n/)
    .filter((name) => name !== '');
}

const always = [
  'extension/package.json',
  'extension/package.nls.json',
  'extension/package.nls.de.json',
  'extension/package.nls.fr.json',
  'extension/dist/extension.js',
  'extension/l10n/bundle.l10n.de.json',
  'extension/l10n/bundle.l10n.fr.json',
  'extension/language-configuration.json',
  'extension/icon.png',
  'extension/readme.md',
  'extension/LICENSE.txt',
];
const never = /^extension\/(src|test|out|tools|node_modules|\.vscode-test)\/|\.(ts|map|vsix)$|package-lock\.json$/;
const serverEntry = `extension/server/${serverName}`;

function check(file, withServer) {
  const files = filesIn(file);
  const lower = files.map((name) => name.toLowerCase());
  const missing = always.filter((name) => !lower.includes(name.toLowerCase()));
  const surplus = files.filter((name) => never.test(name));
  const servers = files.filter((name) => name.startsWith('extension/server/'));
  if (missing.length > 0) {
    fail(`${path.basename(file)} lacks ${missing.join(', ')}`);
  }
  if (surplus.length > 0) {
    fail(`${path.basename(file)} holds files that do not belong there: ${surplus.join(', ')}`);
  }
  if (withServer ? servers.join() !== serverEntry : servers.length > 0) {
    fail(`${path.basename(file)}: unexpected content of the folder server: ${servers.join(', ') || 'nothing'}`);
  }
  const size = (fs.statSync(file).size / 1024 / 1024).toFixed(1);
  console.log(`package: ${file} (${files.length} files, ${size} MB, ${withServer ? 'with' : 'without'} server)`);
}

if (process.platform !== 'win32') {
  fail('the packages are built on Windows');
}
const source = process.env.DPCC_PACKAGE_SERVER || path.join(repository, 'Output', 'Win64', 'Debug', 'Bin', serverName);
if (!fs.existsSync(source)) {
  fail(`server not found: ${source}; build Application/dpcc.LspServer.dproj for Win64 or set DPCC_PACKAGE_SERVER`);
}
if (machineOf(source) !== 0x8664) {
  fail(`${source} is no 64-bit program; the package win32-x64 needs the Win64 build`);
}
const licence = path.join(repository, 'LICENSE');
if (!fs.existsSync(licence)) {
  fail(`licence not found: ${licence}`);
}

fs.mkdirSync(path.dirname(shipped), { recursive: true });
fs.copyFileSync(source, shipped);
fs.mkdirSync(output, { recursive: true });
const withServer = path.join(output, `dpcc.VSCode-${version}-win32-x64.vsix`);
const withoutServer = path.join(output, `dpcc.VSCode-${version}.vsix`);

// The licence lies in the repository once; the packaging tool wants it beside package.json.
const ownLicence = path.join(root, 'LICENSE');
const temporary = fs.mkdtempSync(path.join(os.tmpdir(), 'dpcc-package-'));
const copiedLicence = !fs.existsSync(ownLicence);
try {
  if (copiedLicence) {
    fs.copyFileSync(licence, ownLicence);
  }
  vsce('--target', 'win32-x64', '--out', withServer);
  // Same list of left-out files, and the folder server on top.
  const ignore = path.join(temporary, 'vscodeignore');
  fs.writeFileSync(ignore, `${fs.readFileSync(path.join(root, '.vscodeignore'), 'utf8').trimEnd()}\nserver/**\n`);
  vsce('--ignoreFile', ignore, '--out', withoutServer);
} finally {
  if (copiedLicence) {
    fs.rmSync(ownLicence, { force: true });
  }
  fs.rmSync(temporary, { recursive: true, force: true });
}
check(withServer, true);
check(withoutServer, false);
