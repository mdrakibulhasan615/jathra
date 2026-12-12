// T-008 NFR-03: no privileged Supabase key in the app or the repo files the app ships.
// Prints file names only, never a key value.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { readFileSync, readdirSync, statSync, existsSync } from 'node:fs';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = join(dirname(fileURLToPath(import.meta.url)), '..', '..');
const SKIP = new Set(['tests', 'node_modules', 'build', '.dart_tool', '.gradle', 'generated']);

function* walk(dir) {
  if (!existsSync(dir)) return;
  for (const name of readdirSync(dir)) {
    if (SKIP.has(name) || name.includes('.local.')) continue; // T-047: the mod key file is local only
    const p = join(dir, name);
    const s = statSync(p);
    if (s.isDirectory()) yield* walk(p);
    else if (s.size < 2_000_000) yield p;
  }
}

function jwtRoles(text) {
  const roles = [];
  for (const m of text.matchAll(/eyJ[\w-]+\.(eyJ[\w-]+)\.[\w-]+/g)) {
    try { roles.push(JSON.parse(Buffer.from(m[1], 'base64url').toString()).role); } catch { /* not a JWT */ }
  }
  return roles;
}

test('no service_role JWT or sb_secret_ key in lib/, android/app/, supabase/ (not tests/), tool/, env.local.json', () => {
  const files = [...walk(join(root, 'lib')), ...walk(join(root, 'android', 'app')), ...walk(join(root, 'supabase')), ...walk(join(root, 'tool'))];
  const env = join(root, 'env.local.json');
  if (existsSync(env)) files.push(env);
  const bad = files.filter((f) => {
    const t = readFileSync(f, 'latin1');
    return /sb_secret_/.test(t) || jwtRoles(t).includes('service_role');
  });
  assert.deepEqual(bad, []);
});

test('tool/moderation/mod.local.json is git-ignored', () => {
  // exit 1 (not ignored) throws
  execFileSync('git', ['check-ignore', '-q', 'tool/moderation/mod.local.json'], { cwd: root });
});
