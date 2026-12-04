// T-008 tables with no client write in M1: entitlements, friendships, blocks, plan_limits.
import { test, before } from 'node:test';
import assert from 'node:assert/strict';
import { makeDb, U, visibleRows, tryWrite } from './_harness.mjs';
import { seedRelations } from './_relations.mjs';

let db;
before(async () => {
  db = await makeDb();
  await seedRelations(db, 'friends');
  await db.query(`insert into public.entitlements (user_id) values ($1), ($2)`, [U.owner, U.friend]);
});

test('entitlements: owner reads only own row', async () => {
  const rows = await visibleRows(db, U.owner, 'select user_id from public.entitlements');
  assert.deepEqual(rows.map((x) => x.user_id), [U.owner]);
  assert.equal((await visibleRows(db, U.stranger, 'select * from public.entitlements')).length, 0);
  assert.equal((await visibleRows(db, null, 'select * from public.entitlements')).length, 0);
});

test('entitlements: a client cannot upgrade itself or insert a row', async () => {
  const up = await tryWrite(db, U.owner, `update public.entitlements set plan = 'premium' where user_id = $1`, [U.owner]);
  assert.ok(up.denied || up.rowCount === 0, 'self upgrade blocked');
  const ins = await tryWrite(db, U.stranger, `insert into public.entitlements (user_id, plan) values ($1, 'premium')`, [U.stranger]);
  assert.ok(ins.denied, 'insert blocked');
  const del = await tryWrite(db, U.owner, 'delete from public.entitlements where user_id = $1', [U.owner]);
  assert.ok(del.denied || del.rowCount === 0, 'delete blocked');
  const r = await db.query('select plan from public.entitlements where user_id = $1', [U.owner]);
  assert.equal(r.rows[0].plan, 'free');
});

test('friendships: each side reads the row, others read 0', async () => {
  const mine = await visibleRows(db, U.friend, 'select * from public.friendships');
  assert.equal(mine.length, 1);
  assert.equal((await visibleRows(db, U.owner, 'select * from public.friendships')).length, 3);
  assert.equal((await visibleRows(db, U.stranger, 'select * from public.friendships')).length, 0);
  assert.equal((await visibleRows(db, null, 'select * from public.friendships')).length, 0);
});

test('friendships: a client cannot write', async () => {
  const ins = await tryWrite(db, U.stranger, `insert into public.friendships (requester_id, addressee_id, status)
    values ($1, $2, 'accepted')`, [U.stranger, U.owner]);
  assert.ok(ins.denied, 'self-made friendship blocked');
  const up = await tryWrite(db, U.friend, `update public.friendships set status = 'accepted'`);
  assert.ok(up.denied || up.rowCount === 0);
  const del = await tryWrite(db, U.blocked, 'delete from public.friendships where requester_id = $1', [U.blocked]);
  assert.ok(del.denied || del.rowCount === 0);
  assert.equal((await db.query('select * from public.friendships')).rows.length, 3);
});

test('blocks: the blocker reads own row, the blocked user and others read 0', async () => {
  const own = await visibleRows(db, U.owner, 'select blocked_id from public.blocks where blocker_id = $1', [U.owner]);
  assert.deepEqual(own.map((x) => x.blocked_id), [U.blocked]);
  assert.equal((await visibleRows(db, U.blocked, 'select * from public.blocks where blocker_id = $1', [U.owner])).length, 0);
  assert.equal((await visibleRows(db, U.stranger, 'select * from public.blocks')).length, 0);
  assert.equal((await visibleRows(db, null, 'select * from public.blocks')).length, 0);
});

test('blocks: a client cannot write or remove a block', async () => {
  const ins = await tryWrite(db, U.stranger, 'insert into public.blocks (blocker_id, blocked_id) values ($1, $2)', [U.stranger, U.owner]);
  assert.ok(ins.denied);
  const del = await tryWrite(db, U.blocked, 'delete from public.blocks');
  assert.ok(del.denied || del.rowCount === 0);
  assert.equal((await db.query('select * from public.blocks')).rows.length, 2);
});

test('plan_limits: signed-in users read, signed-out users read 0', async () => {
  assert.ok((await visibleRows(db, U.stranger, 'select * from public.plan_limits')).length >= 2);
  assert.equal((await visibleRows(db, null, 'select * from public.plan_limits')).length, 0);
});

test('plan_limits: a client cannot change limits', async () => {
  const up = await tryWrite(db, U.owner, 'update public.plan_limits set photos_total = 9999');
  assert.ok(up.denied || up.rowCount === 0);
  const ins = await tryWrite(db, U.owner, `insert into public.plan_limits (plan, photos_total, photos_per_place, max_photo_bytes)
    values ('hacker', 1, 1, 1)`);
  assert.ok(ins.denied);
  const del = await tryWrite(db, U.owner, 'delete from public.plan_limits');
  assert.ok(del.denied || del.rowCount === 0);
  const r = await db.query(`select photos_total from public.plan_limits where plan = 'free'`);
  assert.equal(Number(r.rows[0].photos_total), 20);
});
