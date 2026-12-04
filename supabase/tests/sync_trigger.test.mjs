// T-008 sync trigger on place_statuses: newer write wins, older or equal is dropped,
// a future updated_at is clamped to now()+10 min, server_updated_at comes from the server.
import { test, before } from 'node:test';
import assert from 'node:assert/strict';
import { makeDb, U, asCommit } from './_harness.mjs';

let db;
before(async () => { db = await makeDb({ users: [U.owner] }); });

const T0 = '2026-01-01T00:00:00Z';
const get = async (c) => (await db.query(
  `select status, updated_at, server_updated_at from public.place_statuses where user_id = $1 and id = $2`,
  [U.owner, `place:${c}`])).rows[0];
const ins = (c, status, at) => asCommit(db, U.owner, (tx) => tx.query(
  `insert into public.place_statuses (user_id, id, country_id, status, updated_at) values ($1, $2, $3, $4, $5)`,
  [U.owner, `place:${c}`, c, status, at]));
const upd = (c, status, at) => asCommit(db, U.owner, (tx) => tx.query(
  `update public.place_statuses set status = $3, updated_at = $4 where user_id = $1 and id = $2`,
  [U.owner, `place:${c}`, status, at]));
const upsert = (c, status, at) => asCommit(db, U.owner, (tx) => tx.query(
  `insert into public.place_statuses (user_id, id, country_id, status, updated_at) values ($1, $2, $3, $4, $5)
   on conflict (user_id, id) do update set status = excluded.status, updated_at = excluded.updated_at`,
  [U.owner, `place:${c}`, c, status, at]));

test('newer update is kept and server_updated_at moves', async () => {
  await ins('MYS', 'been', T0);
  const a = await get('MYS');
  assert.ok(a.server_updated_at, 'server_updated_at set on insert');
  await upd('MYS', 'lived', '2026-01-02T00:00:00Z');
  const b = await get('MYS');
  assert.equal(b.status, 'lived');
  assert.ok(b.server_updated_at > a.server_updated_at);
});

test('older update is dropped without an error', async () => {
  await ins('THA', 'been', '2026-01-05T00:00:00Z');
  await upd('THA', 'wishlist', '2026-01-04T00:00:00Z');
  const r = await get('THA');
  assert.equal(r.status, 'been');
  assert.equal(r.updated_at.toISOString(), '2026-01-05T00:00:00.000Z');
});

test('equal updated_at is dropped', async () => {
  await ins('JPN', 'been', T0);
  await upd('JPN', 'lived', T0);
  assert.equal((await get('JPN')).status, 'been');
});

test('older upsert (sync push) is dropped, newer upsert is kept', async () => {
  await ins('SGP', 'been', '2026-02-01T00:00:00Z');
  await upsert('SGP', 'wishlist', '2026-01-01T00:00:00Z');
  assert.equal((await get('SGP')).status, 'been');
  await upsert('SGP', 'lived', '2026-03-01T00:00:00Z');
  assert.equal((await get('SGP')).status, 'lived');
});

test('future updated_at is clamped to at most now()+10 min (insert and update)', async () => {
  const far = '2099-01-01T00:00:00Z';
  const limit = () => Date.now() + 10 * 60 * 1000 + 5000;
  await ins('IDN', 'been', far);
  assert.ok((await get('IDN')).updated_at.getTime() <= limit(), 'insert clamped');
  await ins('PHL', 'been', T0);
  await upd('PHL', 'lived', far);
  const r = await get('PHL');
  assert.equal(r.status, 'lived', 'a future write still applies');
  assert.ok(r.updated_at.getTime() <= limit(), 'update clamped');
});

test('client cannot set server_updated_at', async () => {
  await asCommit(db, U.owner, (tx) => tx.query(
    `insert into public.place_statuses (user_id, id, country_id, status, updated_at, server_updated_at)
     values ($1, 'place:VNM', 'VNM', 'been', now(), '2000-01-01T00:00:00Z')`, [U.owner]));
  assert.ok((await get('VNM')).server_updated_at.getTime() > Date.parse('2020-01-01'));
});

test('soft delete via deleted_at with a newer updated_at is kept', async () => {
  await ins('KHM', 'been', T0);
  await asCommit(db, U.owner, (tx) => tx.query(
    `update public.place_statuses set deleted_at = now(), updated_at = '2026-01-02T00:00:00Z' where user_id = $1 and id = 'place:KHM'`,
    [U.owner]));
  const r = await db.query(`select deleted_at from public.place_statuses where id = 'place:KHM'`);
  assert.ok(r.rows[0].deleted_at);
});
