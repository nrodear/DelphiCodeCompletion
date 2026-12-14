// VS Code client of the dpcc language server: starts dpcc.LspServer.exe over stdio and binds it to Delphi files.
// The server is looked up in the setting dpcc.server.path, then in the folder "server" of the extension.
// The settings of the section dpcc reach the server three ways: in initializationOptions at the start, in
// workspace/didChangeConfiguration on each change, and per workspace folder when the server asks with
// workspace/configuration (it registers didChangeConfiguration itself, so no synchronize option is set).
// The extension starts the server process itself, so it knows the process id and with it the log of that server.
// A server that ends without being asked to is started again, a few times; then the user decides.

import * as cp from 'node:child_process';
import * as fs from 'node:fs';
import * as path from 'node:path';
import * as vscode from 'vscode';
import {
  CloseAction,
  DidChangeConfigurationNotification,
  ErrorAction,
  LanguageClient,
  type LanguageClientOptions,
  type ServerOptions,
} from 'vscode-languageclient/node';
import { watchRivals } from './coexistence';
import { selectProject } from './selectProject';
import { findLog, logFolder, RestartBudget, serverIsGone } from './serverLog';

const serverExe = 'dpcc.LspServer.exe';
const pathSetting = 'dpcc.server.path';
const section = 'dpcc';
// Settings the server reads per workspace folder. An empty text would hide in the server the value of a lower level
// (its settings.json, initializationOptions), so it is left out like a value that is not set.
const folderKeys = ['projectFile', 'delphiVersion', 'rtlSourcePath'];

let client: LanguageClient | undefined;
let channel: vscode.LogOutputChannel | undefined;
// Process of the server that runs or ran last, and the folder the servers write their logs to.
let server: cp.ChildProcess | undefined;
let logs: string | undefined;
// Starts and stops run one after the other, so a changed setting never meets a half-started client.
let queue: Promise<void> = Promise.resolve();

export async function activate(context: vscode.ExtensionContext): Promise<void> {
  channel = vscode.window.createOutputChannel('dpcc', { log: true });
  logs = logFolder(cacheRootOf(context));
  context.subscriptions.push(
    channel,
    vscode.commands.registerCommand('dpcc.restartServer', () => restart(context)),
    vscode.commands.registerCommand('dpcc.openLog', () => openLog()),
    vscode.commands.registerCommand('dpcc.selectProject', () => selectProject()),
    vscode.workspace.onDidChangeConfiguration((event) => {
      if (event.affectsConfiguration(pathSetting)) {
        void restart(context);
      }
    }),
  );
  if (process.platform === 'win32') {
    watchRivals(context, channel);
  }
  await restart(context);
}

export async function deactivate(): Promise<void> {
  queue = queue.then(stop);
  await queue;
}

function restart(context: vscode.ExtensionContext): Promise<void> {
  queue = queue.then(stop).then(() => start(context));
  return queue;
}

async function stop(): Promise<void> {
  const running = client;
  const child = server;
  client = undefined;
  if (running !== undefined) {
    try {
      await running.stop();
    } catch {
      // A server that is already gone needs no further stop.
    }
  }
  // The client asks the server to end. One that does not is ended here, since the client does not know the process.
  if (child !== undefined && !(await ended(child, 2000))) {
    child.kill();
  }
}

function ended(child: cp.ChildProcess, withinMs: number): Promise<boolean> {
  if (child.exitCode !== null || child.signalCode !== null) {
    return Promise.resolve(true);
  }
  return new Promise((resolve) => {
    const timer = setTimeout(() => resolve(false), withinMs);
    child.once('exit', () => {
      clearTimeout(timer);
      resolve(true);
    });
  });
}

function cacheRootOf(context: vscode.ExtensionContext): string {
  // Own cache folder below the storage of the extension, apart from the cache of the Delphi plugin.
  return path.join(context.globalStorageUri.fsPath, 'cache');
}

/// Starts the server like the client library does for a command: pipes for stdin and stdout, the first workspace
/// folder as working directory. The library reads stderr into the output channel.
function launch(command: string, args: string[]): Promise<cp.ChildProcess> {
  const folder = vscode.workspace.workspaceFolders?.find((entry) => entry.uri.scheme === 'file')?.uri.fsPath;
  const cwd = folder !== undefined && fs.existsSync(folder) ? folder : undefined;
  return new Promise((resolve, reject) => {
    const child = cp.spawn(command, args, { cwd, windowsHide: true });
    child.once('error', reject);
    if (child.pid !== undefined) {
      server = child;
      resolve(child);
    }
  });
}

/// Opens the log of the server process `pid`, by default of the one that runs; without one the log written last.
/// Returns the file, so a caller can go on with it.
async function openLog(pid: number | undefined = server?.pid): Promise<string | undefined> {
  const file = logs === undefined ? undefined : findLog(logs, pid);
  if (file === undefined) {
    void vscode.window.showInformationMessage(
      vscode.l10n.t('dpcc: No log of the language server found in {0}', logs ?? ''),
    );
    return undefined;
  }
  await vscode.window.showTextDocument(vscode.Uri.file(file));
  return file;
}

/// Shows `message` with the choices `actions`; "Open Log" opens the log of the server process `pid`.
function tell(
  show: (message: string, ...items: string[]) => Thenable<string | undefined>,
  message: string,
  pid: number | undefined,
  restartWith?: vscode.ExtensionContext,
): void {
  const open = vscode.l10n.t('Open Log');
  const again = vscode.l10n.t('Restart Language Server');
  const items = restartWith === undefined ? [open] : [again, open];
  void show(message, ...items).then((choice) => {
    if (choice === open) {
      void openLog(pid);
    } else if (choice === again && restartWith !== undefined) {
      void restart(restartWith);
    }
  });
}

async function start(context: vscode.ExtensionContext): Promise<void> {
  if (process.platform !== 'win32') {
    void vscode.window.showWarningMessage(vscode.l10n.t('dpcc: The language server runs on Windows only.'));
    return;
  }
  const command = findServer(context);
  if (command === undefined) {
    return;
  }
  const cacheRoot = cacheRootOf(context);
  fs.mkdirSync(cacheRoot, { recursive: true });

  // The client talks over stdin and stdout of the process and calls this again when it starts the server anew.
  const serverOptions: ServerOptions = () => launch(command, ['--cache-root', cacheRoot, '--log-level', 'info']);
  const budget = new RestartBudget();
  const clientOptions: LanguageClientOptions = {
    documentSelector: [
      { scheme: 'file', language: 'objectpascal' },
      { scheme: 'file', language: 'pascal' },
    ],
    outputChannel: channel,
    // The server loads the projects before it asks for the settings of each folder; so the first load is right.
    initializationOptions: () => ({ settings: { [section]: pushedSettings() } }),
    errorHandler: {
      error: (error, _message, count) => {
        // A write that fails because the server process is gone can arrive before the close of the connection. A
        // shutdown here would skip "closed" below: the server would stay down without a word.
        if (serverIsGone(error) || (server !== undefined && (server.exitCode !== null || server.signalCode !== null))) {
          return { action: ErrorAction.Continue, handled: true };
        }
        // As the default of the library: go on after up to three errors in a row on the connection.
        return { action: count !== undefined && count <= 3 ? ErrorAction.Continue : ErrorAction.Shutdown };
      },
      // The server ended although nobody stopped it. "handled" keeps the library from showing a message too.
      closed: () => {
        const pid = server?.pid;
        if (budget.allow(Date.now())) {
          const message = vscode.l10n.t('dpcc: The language server ended unexpectedly and is started again.');
          tell(vscode.window.showWarningMessage, message, pid);
          return { action: CloseAction.Restart, message, handled: true };
        }
        const message = vscode.l10n.t(
          'dpcc: The language server ended {0} times within {1} minutes and is not started again.',
          budget.count,
          budget.minutes,
        );
        tell(vscode.window.showErrorMessage, message, pid, context);
        return { action: CloseAction.DoNotRestart, message, handled: true };
      },
    },
    middleware: {
      workspace: {
        configuration: async (params, token, ask) => {
          const answers = await ask(params, token);
          if (!Array.isArray(answers)) {
            return answers;
          }
          return answers.map((answer, index) => withoutBlank(params.items[index]?.section, answer));
        },
        didChangeConfiguration: async (sections, send) => {
          if (sections?.length !== 1 || sections[0] !== section) {
            return send(sections);
          }
          await next.sendNotification(DidChangeConfigurationNotification.type, {
            settings: { [section]: pushedSettings() },
          });
        },
      },
    },
  };
  // The middleware above sends with this client; it runs only after the start.
  const next = new LanguageClient('dpcc', 'Code Completion - dpcc', serverOptions, clientOptions);
  try {
    await next.start();
    client = next;
    const log = logs === undefined ? undefined : (findLog(logs, server?.pid) ?? logs);
    channel?.info(vscode.l10n.t('dpcc: Log of the language server: {0}', log ?? ''));
  } catch (error) {
    const reason = error instanceof Error ? error.message : String(error);
    const message = vscode.l10n.t('dpcc: The language server could not be started: {0}', reason);
    tell(vscode.window.showErrorMessage, message, server?.pid);
  }
}

function isBlank(value: unknown): boolean {
  return typeof value === 'string' && value.trim() === '';
}

/// Copy of the section dpcc without the folder settings that hold an empty text.
function sectionWithoutBlanks(value: unknown): unknown {
  if (value === null || typeof value !== 'object' || Array.isArray(value)) {
    return value;
  }
  const result: Record<string, unknown> = { ...(value as Record<string, unknown>) };
  for (const key of folderKeys) {
    if (isBlank(result[key])) {
      delete result[key];
    }
  }
  return result;
}

/// Answer of workspace/configuration for one item (section "dpcc" or "dpcc.<key>") without empty folder settings.
function withoutBlank(itemSection: string | undefined, answer: unknown): unknown {
  if (itemSection === section) {
    return sectionWithoutBlanks(answer);
  }
  if (folderKeys.some((key) => itemSection === `${section}.${key}`) && isBlank(answer)) {
    return null;
  }
  return answer;
}

/// Section dpcc for initializationOptions and didChangeConfiguration, which apply to all folders of the workspace.
/// With exactly one folder these are its values. With several folders they are the values without a folder (user and
/// workspace settings) and leave out projectFile, which names the file of one folder; each folder gets its own values
/// when the server asks with workspace/configuration.
function pushedSettings(): Record<string, unknown> {
  const folders = vscode.workspace.workspaceFolders ?? [];
  const scope = folders.length === 1 ? folders[0].uri : undefined;
  const value: unknown = vscode.workspace.getConfiguration(undefined, scope).get(section);
  const plain: unknown = value !== null && typeof value === 'object' ? JSON.parse(JSON.stringify(value)) : {};
  const result = sectionWithoutBlanks(plain) as Record<string, unknown>;
  if (folders.length > 1) {
    delete result.projectFile;
  }
  return result;
}

function findServer(context: vscode.ExtensionContext): string | undefined {
  const configured = vscode.workspace.getConfiguration().get<string>(pathSetting, '').trim();
  if (configured !== '') {
    if (fs.existsSync(configured)) {
      return configured;
    }
    offerSettings(vscode.l10n.t('dpcc: Language server not found: {0}', configured));
    return undefined;
  }
  const shipped = context.asAbsolutePath(path.join('server', serverExe));
  if (fs.existsSync(shipped)) {
    return shipped;
  }
  offerSettings(
    vscode.l10n.t(
      'dpcc: No language server found. Enter the path to dpcc.LspServer.exe in the setting dpcc.server.path.',
    ),
  );
  return undefined;
}

function offerSettings(message: string): void {
  const open = vscode.l10n.t('Open Settings');
  void vscode.window.showWarningMessage(message, open).then((choice) => {
    if (choice === open) {
      void vscode.commands.executeCommand('workbench.action.openSettings', pathSetting);
    }
  });
}
