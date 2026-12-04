// T-008 place_statuses access: owner only (SAFE-01). Six viewer types.
import { test, before } from 'node:test';
import assert from 'node:assert/strict';
import { makeDb, U, as, insertPlace, visibleRows, tryWrite } from './_harness.mjs';
import { seedRelations } from './_relations.mjs';

let db;
before(async () => {
  db = await makeDb();
  await seedRelations(db, 'link'); // most open owner setting: places must still be owner only
  await insertPlace(db, U.owner, 'MYS');
  await insertPlace(db, U.owner, 'JPN', { status: 'wishlist' });
  await insertPlace(db, U.friend, 'THA');
});

const SEL = 'select * from public.place_statuses where user_id = $1';

test('owner reads own places', async () => {
  assert.equal((await visibleRows(db, U.owner, SEL, [U.owner])).length, 2);
  assert.equal((await visibleRows(db, U.owner, 'select * from public.place_statuses')).length, 2, 'only own rows');
});

for (const [name, uid] of [['friend', U.friend], ['link viewer', U.linkViewer], ['stranger', U.stranger],
  ['blocked user', U.blocked], ['user who blocked the owner', U.blocker], ['signed-out user', null]]) {
  test(`${name} reads 0 owner places`, async () => {
    assert.equal((await visibleRows(db, uid, SEL, [U.owner])).length, 0);
  });
}

test('owner inserts, updates and deletes own place', async () => {
  await as(db, U.owner, async (tx) => {
    await tx.query(`insert into public.place_statuses (user_id, id, country_id, status, updated_at)
      values ($1, 'place:SGP', 'SGP', 'lived', now())`, [U.owner]);
    const up = await tx.query(`update public.place_statuses set status = 'been', updated_at = now() + interval '1 second'
      where user_id = $1 and id = 'place:SGP'`, [U.owner]);
    assert.equal(up.affectedRows, 1);
    const del = await tx.query(`delete from public.place_statuses where user_id = $1 and id = 'place:SGP'`, [U.owner]);
    assert.equal(del.affectedRows, 1);
  });
});

test('owner cannot insert a place with another user_id', async () => {
  const r = await tryWrite(db, U.owner, `insert into public.place_statuses (user_id, id, country_id, status, updated_at)
    values ($1, 'place:KOR', 'KOR', 'been', now())`, [U.stranger]);
  assert.ok(r.denied, 'insert for another user must be denied');
});

test('owner cannot move a row to another user_id', async () => {
  const r = await tryWrite(db, U.owner, `update public.place_statuses set user_id = $1, updated_at = now() + interval '1 minute'
    where user_id = $2 and id = 'place:MYS'`, [U.stranger, U.owner]);
  assert.ok(r.denied || r.rowCount === 0);
  const still = await db.query(`select 1 from public.place_statuses where user_id = $1 and id = 'place:MYS'`, [U.owner]);
  assert.equal(still.rows.length, 1);
});

for (const [name, uid] of [['friend', U.friend], ['stranger', U.stranger], ['blocked user', U.blocked], ['signed-out user', null]]) {
  test(`${name} cannot update or delete owner places`, async () => {
    const up = await tryWrite(db, uid, `update public.place_statuses set status = 'lived', updated_at = now() + interval '1 minute'
      where user_id = $1`, [U.owner]);
    assert.ok(up.denied || up.rowCount === 0, 'update blocked');
    const del = await tryWrite(db, uid, 'delete from public.place_statuses where user_id = $1', [U.owner]);
    assert.ok(del.denied || del.rowCount === 0, 'delete blocked');
    const r = await db.query(`select status from public.place_statuses where user_id = $1 order by id`, [U.owner]);
    assert.deepEqual(r.rows.map((x) => x.status), ['wishlist', 'been']);
  });
}

test('signed-out user cannot insert a place', async () => {
  const r = await tryWrite(db, null, `insert into public.place_statuses (user_id, id, country_id, status, updated_at)
    values ($1, 'place:KOR', 'KOR', 'been', now())`, [U.owner]);
  assert.ok(r.denied);
});
