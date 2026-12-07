// SPDX-License-Identifier: MIT
// Real loopback transport smoke, separate from synthetic handler tests.
import assert from 'node:assert/strict';
import { spawn, spawnSync } from 'node:child_process';
import { randomUUID } from 'node:crypto';
import { mkdtemp, rm } from 'node:fs/promises';
import { createServer } from 'node:net';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { setTimeout as delay } from 'node:timers/promises';

const here = fileURLToPath(new URL('.', import.meta.url));
const base = 'http://127.0.0.1:8766';
const token = randomUUID(); // Synthetic, never read the reader's token.
const auth = { Authorization: 'Bearer ' + token };
const dir = await mkdtemp(join(tmpdir(), 'taskbook-http-'));
const db = join(dir, 'tasks.sqlite');
let server;
let closed;
let logs = '';

function cli(...args) {
  const r = spawnSync('racket', ['cli.rkt', db, ...args],
    { cwd: here, encoding: 'utf8', timeout: 15000 });
  if (r.error) throw r.error;
  assert.equal(r.status, 0, r.stderr);
  return r.stdout;
}

async function request(path, { method = 'GET', body, authorized = true,
                               json = true } = {}) {
  const headers = authorized ? { ...auth } : {};
  if (body !== undefined && json) headers['Content-Type'] = 'application/json';
  const r = await fetch(base + path, {
    method, body, headers, redirect: 'error',
    signal: AbortSignal.timeout(3000),
  });
  assert.match(r.headers.get('content-type') || '', /^application\/json\b/i);
  assert.equal(r.headers.get('cache-control'), 'no-store');
  return { status: r.status, body: await r.json(), headers: r.headers };
}

async function expect(path, options, status, body) {
  const r = await request(path, options);
  assert.equal(r.status, status, path);
  if (body !== undefined) assert.deepEqual(r.body, body);
  else assert.equal(typeof r.body.error, 'string');
  return r;
}

async function stop() {
  if (!server) return;
  const child = server;
  if (child.exitCode === null && child.signalCode === null) child.kill('SIGTERM');
  const timer = setTimeout(() => {
    if (child.exitCode === null && child.signalCode === null) child.kill('SIGKILL');
  }, 3000);
  try { await closed; }
  finally { clearTimeout(timer); server = undefined; }
}

async function start(expected) {
  // Fail rather than use or stop a reader's service on the teaching port.
  const probe = createServer();
  await new Promise((resolve, reject) => {
    probe.once('error', reject);
    probe.listen(8766, '127.0.0.1', resolve);
  });
  await new Promise((resolve, reject) => probe.close(e => e ? reject(e) : resolve()));
  server = spawn('racket', ['api.rkt', db], {
    cwd: here, env: { ...process.env, TASKBOOK_TOKEN: token },
    stdio: ['ignore', 'pipe', 'pipe'],
  });
  let spawnError;
  server.on('error', e => { spawnError = e; });
  closed = new Promise(resolve => server.once('close', resolve));
  for (const stream of [server.stdout, server.stderr])
    stream.on('data', b => { logs = (logs + b.toString()).slice(-8000); });
  const deadline = Date.now() + 30000;
  while (Date.now() < deadline) {
    if (spawnError) throw spawnError;
    if (server.exitCode !== null || server.signalCode !== null)
      throw new Error('Taskbook server exited before readiness');
    let response;
    try { response = await request('/tasks'); }
    catch (e) {
      // Retry only connection/timeout errors; malformed HTTP/JSON is a failure.
      if (!(e instanceof TypeError || e.name === 'TimeoutError')) throw e;
      await delay(200);
      continue;
    }
    // The synthetic token and unique seeded task identify our own process.
    assert.equal(response.status, 200);
    assert.deepEqual(response.body, expected);
    return;
  }
  throw new Error('Taskbook HTTP readiness timeout');
}

const task = { id: 1, title: 'Read ' + randomUUID(), done: false };
const added = { id: 2, title: 'Learn HTTP', done: false };
const snapshot = (...tasks) => ({ version: 1, tasks });
try {
  cli('init');
  cli('add', task.title);
  await start(snapshot(task));
  const unauthorized = await expect('/tasks', { authorized: false }, 401);
  assert.equal(unauthorized.headers.get('www-authenticate'), 'Bearer');
  await expect('/missing', {}, 404);
  const method = await expect('/tasks', { method: 'DELETE' }, 405);
  assert.equal(method.headers.get('allow'), 'GET, POST');
  await expect('/tasks', { method: 'POST', body: '{' }, 400);
  await expect('/tasks', { method: 'POST', body: '{"title":"ignored"}', json: false }, 415);
  await expect('/tasks', { method: 'POST', body: ' '.repeat(4097) }, 413);
  await expect('/tasks', {}, 200, snapshot(task));
  await expect('/tasks', { method: 'POST', body: '{"title":" Learn HTTP "}' },
    201, snapshot(task, added));
  const completed = { ...added, done: true };
  await expect('/tasks/2/completion', { method: 'POST', body: '{"done":true}' },
    200, snapshot(task, completed));
  await expect('/tasks/99/completion', { method: 'POST', body: '{"done":false}' }, 404);
  await stop();
  assert.deepEqual(JSON.parse(cli('export')), snapshot(task, completed));
  cli('reopen', '2');
  await start(snapshot(task, added));
  await expect('/tasks', {}, 200, snapshot(task, added));
  console.log('Taskbook loopback HTTP, CLI and restart smoke passed');
} catch (e) {
  if (logs) console.error(logs);
  throw e;
} finally {
  await stop();
  await rm(dir, { recursive: true, force: true });
}
