// Where the server writes its log, and how often a server that ended is started again.

import * as fs from 'node:fs';
import * as path from 'node:path';

/// Folder of the logs below the folder the server gets with --cache-root.
export function logFolder(cacheRoot: string): string {
  return path.join(cacheRoot, 'Logs', 'LspServer');
}

function modified(file: string): number {
  try {
    return fs.statSync(file).mtimeMs;
  } catch {
    return 0;
  }
}

/// Log of the server process `pid`; the server names the file lsp-<date>-<process id>.log. Without `pid`, or if
/// that process wrote none, the log written last. Several windows of VS Code share the folder, each with its own
/// server, so the process id tells them apart.
export function findLog(folder: string, pid?: number): string | undefined {
  let names: string[];
  try {
    names = fs.readdirSync(folder);
  } catch {
    return undefined;
  }
  const logs = names
    .map((name) => /^lsp-\d+-(\d+)\.log$/.exec(name))
    .filter((match): match is RegExpExecArray => match !== null)
    .map((match) => ({ file: path.join(folder, match[0]), pid: Number(match[1]) }))
    .map((log) => ({ ...log, time: modified(log.file) }))
    .sort((a, b) => b.time - a.time);
  const own = pid === undefined ? undefined : logs.find((log) => log.pid === pid);
  return (own ?? logs[0])?.file;
}

/// Tells whether an error on the connection means that the server process is gone: the write went into a pipe whose
/// other end is closed. The close of the connection follows then and decides about the new start.
export function serverIsGone(error: unknown): boolean {
  const code = (error as { code?: unknown } | null | undefined)?.code;
  return code === 'EPIPE' || code === 'ERR_STREAM_DESTROYED' || code === 'ECONNRESET' || code === 'EOF';
}

/// Decides like the default of the client library: a server that ended is started again up to `limit` times within
/// `spanMs`; one more end in that time and it stays down.
export class RestartBudget {
  private readonly ends: number[] = [];

  constructor(
    readonly limit: number = 4,
    readonly spanMs: number = 3 * 60 * 1000,
  ) {}

  /// Notes an end at the time `now` and tells whether the server may start again.
  allow(now: number): boolean {
    this.ends.push(now);
    while (now - this.ends[0] > this.spanMs) {
      this.ends.shift();
    }
    return this.ends.length <= this.limit;
  }

  /// Ends within the time span, counted at the last call of allow.
  get count(): number {
    return this.ends.length;
  }

  get minutes(): number {
    return Math.round(this.spanMs / 60000);
  }
}
