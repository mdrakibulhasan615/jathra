// T-008 profile access per viewer type.
// Row rule (T-048): own row only; friends read through rpcs.
// can_view_profile: owner always; accepted friend ('link' is closed since T-046);
// never when a block exists in either direction; never for signed-out users.
import { test, before } from 'node:test';
import assert from 'node:assert/strict';
import { makeDb, U, visibleRows, tryWrite } from './_harness.mjs';
import { seedRelations, setVisibility } from './_relations.mjs';

let db;
before(async () => {
  db = await makeDb();
  await seedRelations(db, 'friends');
  // Friends-only rules need a username on both sides.
  await db.exec(`update public.profiles set age_confirmed_at = now(), username = 'u_' || right(id::text, 2)`);
});

const SEL = 'select id from public.profiles where id = $1';
const sees = async (uid) => (await visibleRows(db, uid, SEL, [U.owner])).length === 1;

const CASES = [
  // [viewer, uid, sees when 'friends', sees when 'link']
  ['owner', U.owner, true, true],
  ['friend', U.friend, false, false],
  ['link viewer', U.linkViewer, false, false],
  ['stranger', U.stranger, false, false],
  ['blocked user (owner blocked them, also a friend)', U.blocked, false, false],
  ['user who blocked the owner (also a friend)', U.blocker, false, false],
  ['signed-out user', null, false, false],
];

for (const [name, uid, onFriends, onLink] of CASES) {
  test(`profile: ${name} sees=${onFriends} (friends), sees=${onLink} (link)`, async () => {
    await setVisibility(db, 'friends');
    assert.equal(await sees(uid), onFriends, 'visibility friends');
    await setVisibility(db, 'link');
    assert.equal(await sees(uid), onLink, 'visibility link');
    await setVisibility(db, 'friends');
  });
}

test('can_view_profile matches the rule (direct call)', async () => {
  await setVisibility(db, 'friends');
  const f = async (v) => (await db.query('select private.can_view_profile($1, $2) as ok', [v, U.owner])).rows[0].ok;
  assert.equal(await f(U.friend), true);
  assert.equal(await f(U.stranger), false);
  assert.equal(await f(U.blocked), false);
  assert.equal(await f(U.blocker), false);
  await setVisibility(db, 'link');
  assert.equal(await f(U.linkViewer), false);
  assert.equal(await f(U.blocked), false);
  assert.equal(await f(U.blocker), false);
  await setVisibility(db, 'friends');
});

test('pending friendship gives no access', async () => {
  await db.query(`insert into public.friendships (requester_id, addressee_id, status) values ($1, $2, 'pending')`,
    [U.stranger, U.owner]);
  await setVisibility(db, 'friends');
  assert.equal(await sees(U.stranger), false);
});

test('a client cannot change profile visibility (T-046)', async () => {
  const r = await tryWrite(db, U.owner, `update public.profiles set profile_visibility = 'link' where id = $1`, [U.owner]);
  assert.equal(r.denied, true);
});

for (const [name, uid] of [['friend', U.friend], ['link viewer', U.linkViewer], ['signed-out user', null]]) {
  test(`${name} cannot update or delete the owner profile`, async () => {
    await setVisibility(db, 'link');
    const up = await tryWrite(db, uid, `update public.profiles set profile_visibility = 'friends' where id = $1`, [U.owner]);
    assert.ok(up.denied || up.rowCount === 0, 'update blocked');
    const del = await tryWrite(db, uid, 'delete from public.profiles where id = $1', [U.owner]);
    assert.ok(del.denied || del.rowCount === 0, 'delete blocked');
    const r = await db.query('select profile_visibility from public.profiles where id = $1', [U.owner]);
    assert.equal(r.rows[0].profile_visibility, 'link');
    await setVisibility(db, 'friends');
  });
}

test('a client cannot insert a profile for another user', async () => {
  await db.query('insert into auth.users (id) values ($1)', ['00000000-0000-4000-8000-000000000099']);
  await db.query('delete from public.profiles where id = $1', ['00000000-0000-4000-8000-000000000099']);
  const r = await tryWrite(db, U.stranger, 'insert into public.profiles (id) values ($1)', ['00000000-0000-4000-8000-000000000099']);
  assert.ok(r.denied, 'insert of a foreign profile must be denied');
});
