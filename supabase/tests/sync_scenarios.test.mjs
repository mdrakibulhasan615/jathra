// T-011: the shared sync scenarios (test/fixtures/sync_scenarios.json) against the real trigger.
// The Dart FakeRemote runs the same file, so this proves the fake matches the server.
import { test, before, beforeEach } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import { makeDb, U, asCommit } from './_harness.mjs';

const here = dirname(fileURLToPath(import.meta.url));
const S = JSON.parse(readFileSync(join(here, '..', '..', 'test', 'fixtures', 'sync_scenarios.json'), 'utf8'));

let db;
before(async () => { db = await makeDb({ users: [U.owner] }); });
beforeEach(async () => { await db.query('delete from public.place_statuses'); });

// The app push: one upsert on (user_id, id) with every column, as the signed-in owner.
const push = (w) => asCommit(db, U.owner, (tx) => tx.query(
  `insert into public.place_statuses (user_id, id, country_id, status, updated_at, deleted_at)
   values ($1, $2, $3, $4, $5, $6)
   on conflict (user_id, id) do update set status = excluded.status, updated_at = excluded.updated_at,
     deleted_at = excluded.deleted_at`,
  [U.owner, `place:${w.country}`, w.country, w.status, w.updated_at, w.deleted_at ?? null]));

const rows = async () => (await db.query(
  `select country_id, status, updated_at, deleted_at from public.place_statuses where user_id = $1`, [U.owner])).rows;

function check(actual, expect, withTime) {
  assert.deepEqual(actual.map((r) => r.country_id).sort(), Object.keys(expect).sort(), 'one row per country');
  for (const r of actual) {
    const e = expect[r.country_id];
    assert.equal(r.deleted_at !== null, e.deleted, `${r.country_id} deleted`);
    if (e.status) assert.equal(r.status, e.status, `${r.country_id} status`);
    if (withTime) assert.equal(r.updated_at.toISOString(), new Date(e.updated_at).toISOString(), `${r.country_id} updated_at`);
  }
}

for (const s of S.server) {
  test(`server: ${s.name}`, async () => {
    for (const w of s.writes) await push(w);
    check(await rows(), s.expect, true);
  });
}

// Final local row per country on one device: the last edit; a clear keeps the old status.
function localRows(edits) {
  const out = {};
  for (const e of edits) {
    const old = out[e.country];
    out[e.country] = e.clear
      ? { country: e.country, status: old.status, updated_at: e.at, deleted_at: e.at }
      : { country: e.country, status: e.status, updated_at: e.at, deleted_at: null };
  }
  return Object.values(out);
}

for (const s of S.two_device) {
  for (const order of [['a', 'b'], ['b', 'a']]) {
    test(`two devices (${order.join(' then ')}): ${s.name}`, async () => {
      for (const d of order) for (const r of localRows(s[d])) await push(r);
      check(await rows(), s.expect, false);
    });
  }
}
