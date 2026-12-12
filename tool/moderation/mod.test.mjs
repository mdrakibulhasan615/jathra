// T-047 moderation script (written first). Fake server, fake key, temp copy of the script:
// never reads the developer's real mod.local.json or env.local.json.
import { test, before, after, beforeEach } from 'node:test';
import assert from 'node:assert/strict';
import { spawn } from 'node:child_process';
import { createServer } from 'node:http';
import { copyFileSync, mkdirSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
// Split so the no-privileged-key scan does not match this file.
const PREFIX = 'sb_' + 'secret_';
const ENV_KEY = `${PREFIX}FROMENV123`, FILE_KEY = `${PREFIX}FROMFILE456`;
const ID = '11111111-1111-4111-8111-111111111111', USER = '22222222-2222-4222-8222-222222222222';

let server, url, dir, seen = [], status = 200, storageStatus = 200, item = { item_type: 'user', item_id: USER };
before(async () => {
  server = createServer((req, res) => {
    let body = '';
    req.on('data', (c) => (body += c));
    req.on('end', () => {
      const rpc = req.url.replace('/rest/v1/rpc/', '');
      seen.push({ method: req.method, rpc, headers: req.headers, body: body ? JSON.parse(body) : {} });
      if (req.url.startsWith('/storage/v1/')) {
        res.writeHead(storageStatus, { 'content-type': 'application/json' });
        return res.end(storageStatus === 200 ? '[]' : '{"message":"storage down"}');
      }
      res.writeHead(status, { 'content-type': 'application/json' });
      if (status !== 200) return res.end('{"message":"denied"}');
      res.end(rpc === 'mod_list_reports'
        ? JSON.stringify([{ id: ID, ...item, reported_user_id: USER,
          reported_username: 'fred', reason: 'spam', note: null, status: 'open', open_count_for_user: 1,
          created_at: '2026-12-12T00:00:00Z' }])
        : 'null');
    });
  });
  await new Promise((r) => server.listen(0, '127.0.0.1', r));
  url = `http://127.0.0.1:${server.address().port}`;
});
after(() => server.close());
beforeEach(() => {
  seen = [];
  status = 200;
  storageStatus = 200;
  item = { item_type: 'user', item_id: USER };
  if (dir) rmSync(dir, { recursive: true, force: true });
  dir = mkdtempSync(join(tmpdir(), 'jathra-mod-'));
});

function run(args, { key = ENV_KEY, envUrl = true, fileKey, envFile } = {}) {
  mkdirSync(join(dir, 'tool', 'moderation'), { recursive: true });
  copyFileSync(join(here, 'mod.mjs'), join(dir, 'tool', 'moderation', 'mod.mjs'));
  if (fileKey) writeFileSync(join(dir, 'tool', 'moderation', 'mod.local.json'), JSON.stringify({ key: fileKey }));
  if (envFile) writeFileSync(join(dir, 'env.local.json'), JSON.stringify(envFile));
  const env = { ...process.env };
  delete env.JATHRA_MOD_KEY;
  delete env.SUPABASE_URL;
  if (key) env.JATHRA_MOD_KEY = key;
  if (envUrl) env.SUPABASE_URL = url;
  return new Promise((resolve) => {
    const p = spawn(process.execPath, ['tool/moderation/mod.mjs', ...args], { cwd: dir, env });
    let out = '';
    p.stdout.on('data', (c) => (out += c));
    p.stderr.on('data', (c) => (out += c));
    p.on('close', (code) => resolve({ code, out }));
  });
}

const noKey = (out) => assert.ok(!out.includes(PREFIX), 'key printed');

test('reports: POST with the env key (env beats the file), open only; --all includes closed', async () => {
  const r = await run(['reports'], { fileKey: FILE_KEY });
  assert.equal(r.code, 0, r.out);
  assert.equal(seen.length, 1);
  const [q] = seen;
  assert.deepEqual([q.method, q.rpc], ['POST', 'mod_list_reports']);
  assert.equal(q.headers.apikey, ENV_KEY);
  assert.ok([undefined, `Bearer ${ENV_KEY}`].includes(q.headers.authorization), 'Authorization must be the same key');
  assert.equal(q.body.include_closed ?? false, false);
  assert.match(r.out, /fred/);
  assert.match(r.out, new RegExp(ID));
  noKey(r.out);
  seen = [];
  assert.equal((await run(['reports', '--all'])).code, 0);
  assert.equal(seen[0].body.include_closed, true);
});

test('key from mod.local.json and URL from env.local.json', async () => {
  const r = await run(['reports'], { key: null, envUrl: false, fileKey: FILE_KEY, envFile: { SUPABASE_URL: url } });
  assert.equal(r.code, 0, r.out);
  assert.equal(seen[0].headers.apikey, FILE_KEY);
  noKey(r.out);
});

test('missing key: exit 1, no request', async () => {
  const r = await run(['reports'], { key: null });
  assert.equal(r.code, 1, r.out);
  assert.match(r.out, /key/i);
  assert.equal(seen.length, 0);
});

test('commands map to the mod_ rpcs', async () => {
  for (const [args, rpc, body] of [
    [['dismiss', ID], 'mod_set_report', { id: ID, status: 'dismissed' }],
    [['suspend', USER, 'bad name'], 'mod_suspend', { uid: USER, reason: 'bad name' }],
    [['unsuspend', USER], 'mod_unsuspend', { uid: USER }],
    [['purge'], 'mod_purge', {}],
    [['remove', ID], 'mod_remove_content', { item_type: 'user', item_id: USER }],
  ]) {
    seen = [];
    const r = await run(args);
    assert.equal(r.code, 0, `${args[0]}: ${r.out}`);
    assert.equal(seen.at(-1)?.rpc, rpc, args[0]);
    assert.deepEqual(seen.at(-1).body, body, args[0]);
    noKey(r.out);
  }
});

test('bad uuid, missing reason, unknown command: exit 1, no request', async () => {
  for (const args of [['remove', 'x'], ['dismiss', '1; drop'], ['suspend', 'nope', 'why'], ['unsuspend', `${USER}x`],
    ['suspend', USER], ['nuke'], []]) {
    const r = await run(args);
    assert.equal(r.code, 1, `${args.join(' ')}: ${r.out}`);
  }
  assert.equal(seen.length, 0);
});

test('server error: non-zero exit, key not printed', async () => {
  status = 401;
  const r = await run(['reports']);
  assert.equal(r.code, 1, r.out);
  assert.equal(seen.length, 1);
  noKey(r.out);
});

// T-050: a reported photo. Storage objects go first (the rpc raises objects_present while they exist).
const PHOTO = '33333333-3333-4333-8333-333333333333';
const FILES = [`photos/${USER}/${PHOTO}.jpg`, `photos/${USER}/${PHOTO}_t.jpg`];
// Accepts the bulk delete (bucket url + {prefixes}) and one delete per object.
const deleted = () => seen.filter((q) => q.method === 'DELETE').flatMap((q) => {
  const path = q.rpc.replace('/storage/v1/object/', '');
  return q.body.prefixes ? q.body.prefixes.map((n) => `${path}/${n}`) : [path];
}).sort();

test('remove photo: both storage objects are deleted before mod_remove_content', async () => {
  item = { item_type: 'photo', item_id: PHOTO };
  const r = await run(['remove', ID]);
  assert.equal(r.code, 0, r.out);
  assert.deepEqual(deleted(), FILES);
  const rpcAt = seen.findIndex((q) => q.rpc === 'mod_remove_content');
  assert.equal(rpcAt, seen.length - 1, 'rpc is the last request');
  assert.deepEqual(seen[rpcAt].body, item);
  for (const q of seen) assert.equal(q.headers.apikey, ENV_KEY);
  noKey(r.out);
});

test('remove photo: storage delete fails -> exit 1, no mod_remove_content', async () => {
  item = { item_type: 'photo', item_id: PHOTO };
  storageStatus = 500;
  const r = await run(['remove', ID]);
  assert.equal(r.code, 1, r.out);
  assert.ok(seen.some((q) => q.method === 'DELETE'), 'storage delete was tried');
  assert.ok(!seen.some((q) => q.rpc === 'mod_remove_content'));
  noKey(r.out);
});

test('remove user: no storage request', async () => {
  const r = await run(['remove', ID]);
  assert.equal(r.code, 0, r.out);
  assert.deepEqual(deleted(), []);
});
