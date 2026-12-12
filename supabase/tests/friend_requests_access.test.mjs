// T-046 friend requests (written first). Contract for the Builder:
//   supabase/migrations/20261214000100_m3_friend_requests.sql (additive only)
//   public.send_friend_request(target_username text) -> 'friend' | 'outgoing'
//   public.accept_friend_request(requester uuid), public.remove_friend(other uuid) (decline/cancel/remove)
//   public.list_friends() -> (user_id, username, state 'friend'|'incoming'|'outgoing')
//   All: security definer, search_path='', authenticated only, errors P0001.
//   private.friend_request_log(user_id, created_at): no client access, 20 sends per 24 h.
import { test, before, beforeEach, describe } from 'node:test';
import assert from 'node:assert/strict';
import { makeDb, migrationFiles, U, as, asCommit, visibleRows, tryWrite, isDenied } from './_harness.mjs';

const EXTRA = Array.from({ length: 21 }, (_, i) => `00000000-0000-4000-8000-0000000001${String(i).padStart(2, '0')}`);
const NAMES = { owner: 'olga', friend: 'fred', linkViewer: 'lina', stranger: 'sam', blocked: 'bea', blocker: 'bob' };
const SIGS = ['send_friend_request(text)', 'accept_friend_request(uuid)', 'remove_friend(uuid)', 'list_friends()'];

let db;
before(async () => {
  db = await makeDb({ users: [...Object.values(U), ...EXTRA] });
  const set = 'update public.profiles set age_confirmed_at = now(), username = $2 where id = $1';
  for (const [k, n] of Object.entries(NAMES)) await db.query(set, [U[k], n]);
  for (const [i, id] of EXTRA.entries()) await db.query(set, [id, `user_${i}`]);
});
beforeEach(async () => {
  await db.exec('delete from public.friendships; delete from public.blocks;');
  await db.exec('delete from private.friend_request_log').catch(() => {}); // missing before the migration
  await db.query('update public.profiles set age_confirmed_at = now()');
});

const call = (uid, sql, params = []) => asCommit(db, uid, async (tx) => (await tx.query(sql, params)).rows);
const send = async (uid, name) => (await call(uid, 'select public.send_friend_request($1) r', [name]))[0].r;
const accept = (uid, requester) => call(uid, 'select public.accept_friend_request($1)', [requester]);
const remove = (uid, other) => call(uid, 'select public.remove_friend($1)', [other]);
const list = async (uid) => (await call(uid, 'select user_id, username, state from public.list_friends()'))
  .map((r) => `${r.username}:${r.state}:${r.user_id}`).sort();
const entry = (who, state) => `${NAMES[who]}:${state}:${U[who]}`;
const raises = (p, msg) => assert.rejects(p, (e) => {
  assert.equal(e.code, 'P0001', `${e.code} ${e.message}`);
  assert.equal(e.message, msg);
  return true;
});
// The friend-read rule (T-048: the profile row itself is own-row only).
const sees = async (viewer, target) =>
  (await db.query('select private.can_view_profile($1, $2) ok', [viewer, target])).rows[0].ok;
const ships = async () => (await db.query('select requester_id, addressee_id, status from public.friendships')).rows;
const logged = async (uid) =>
  (await db.query('select count(*)::int n from private.friend_request_log where user_id = $1', [uid])).rows[0].n;
const block = (a, b) => db.query('insert into public.blocks (blocker_id, blocked_id) values ($1, $2)', [a, b]);
const befriend = async () => { await send(U.owner, NAMES.friend); await accept(U.friend, U.owner); };

test('migration file _m3_friend_requests.sql exists', () => {
  const names = migrationFiles().map((f) => f.split(/[\\/]/).pop());
  assert.ok(names.includes('20261214000100_m3_friend_requests.sql'), names.join(','));
});

describe('access per viewer', () => {
  test('pending: stored as pending, no access either way, no access for stranger or signed-out', async () => {
    assert.equal(await send(U.owner, NAMES.friend), 'outgoing');
    assert.deepEqual(await ships(), [{ requester_id: U.owner, addressee_id: U.friend, status: 'pending' }]);
    assert.equal(await sees(U.friend, U.owner), false, 'addressee');
    assert.equal(await sees(U.owner, U.friend), false, 'requester');
    assert.equal(await sees(U.stranger, U.owner), false);
    assert.equal(await sees(null, U.owner), false);
  });

  test('friend: both sides see each other; stranger and signed-out do not', async () => {
    await befriend();
    assert.equal(await sees(U.friend, U.owner), true);
    assert.equal(await sees(U.owner, U.friend), true);
    for (const v of [U.stranger, null]) {
      assert.equal(await sees(v, U.owner), false, String(v));
      assert.equal(await sees(v, U.friend), false, String(v));
    }
  });

  for (const [who, by, other] of [['requester', U.owner, U.friend], ['addressee', U.friend, U.owner]]) {
    test(`removed by ${who}: access cut at once, row gone, remove twice is fine`, async () => {
      await befriend();
      await remove(by, other);
      assert.equal(await sees(U.friend, U.owner), false);
      assert.equal(await sees(U.owner, U.friend), false);
      assert.deepEqual(await ships(), []);
      await remove(by, other);
    });
  }

  test("'link' visibility gives no access (closed)", async () => {
    await db.query("update public.profiles set profile_visibility = 'link' where id = $1", [U.owner]);
    assert.equal(await sees(U.stranger, U.owner), false);
    assert.equal(await sees(U.linkViewer, U.owner), false);
    await db.query("update public.profiles set profile_visibility = 'friends' where id = $1", [U.owner]);
  });

  test('client cannot set profile_visibility', async () => {
    const r = await tryWrite(db, U.owner, "update public.profiles set profile_visibility = 'link' where id = $1", [U.owner]);
    assert.ok(r.denied, JSON.stringify(r));
  });
});

describe('no direct writes, signed-out', () => {
  test('friendships: no client insert, update or delete', async () => {
    await send(U.owner, NAMES.friend);
    for (const uid of [U.owner, U.friend, U.stranger, null]) {
      const ins = await tryWrite(db, uid,
        "insert into public.friendships (requester_id, addressee_id, status) values ($1, $2, 'accepted')", [U.stranger, U.owner]);
      assert.ok(ins.denied, `insert ${uid}`);
      for (const sql of ["update public.friendships set status = 'accepted'", 'delete from public.friendships']) {
        const r = await tryWrite(db, uid, sql);
        assert.ok(r.denied || r.rowCount === 0, `${uid}: ${sql}`);
      }
    }
    assert.equal((await ships())[0].status, 'pending');
  });

  test('client cannot clear the username; rename still works', async () => {
    const set = 'update public.profiles set username = $2 where id = $1';
    await assert.rejects(call(U.owner, set, [U.owner, null]), { code: 'P0001', message: 'username_required' });
    try {
      await call(U.owner, set, [U.owner, 'olga_2']);
      const r = await db.query('select username from public.profiles where id = $1', [U.owner]);
      assert.equal(r.rows[0].username, 'olga_2');
    } finally {
      await db.query(set, [U.owner, NAMES.owner]);
    }
  });

  test('friend_request_log: no client read or write', async () => {
    await send(U.owner, NAMES.friend);
    for (const uid of [U.owner, U.stranger, null]) {
      await assert.rejects(as(db, uid, (tx) => tx.query('select * from private.friend_request_log')), (e) => isDenied(e), String(uid));
      const del = await tryWrite(db, uid, 'delete from private.friend_request_log');
      assert.ok(del.denied, `delete ${uid}`);
    }
  });

  test('rpcs: security definer, empty search_path, authenticated only', async () => {
    for (const sig of SIGS) {
      const f = `public.${sig}`;
      const p = (await db.query('select prosecdef, proconfig from pg_proc where oid = $1::regprocedure', [f])).rows[0];
      assert.equal(p.prosecdef, true, sig);
      assert.deepEqual(p.proconfig, ['search_path=""'], sig);
      const r = (await db.query(`select has_function_privilege('anon', $1, 'execute') a,
        has_function_privilege('authenticated', $1, 'execute') b`, [f])).rows[0];
      assert.deepEqual(r, { a: false, b: true }, sig);
    }
  });

  test('rpc argument names (the app calls by name)', async () => {
    const names = async (f) => (await db.query('select proargnames n from pg_proc where oid = $1::regprocedure', [f])).rows[0].n;
    assert.deepEqual(await names('public.send_friend_request(text)'), ['target_username']);
    assert.deepEqual(await names('public.accept_friend_request(uuid)'), ['requester']);
    assert.deepEqual(await names('public.remove_friend(uuid)'), ['other']);
    assert.deepEqual(await names('public.list_friends()'), ['user_id', 'username', 'state']);
  });

  test('signed-out calls are denied', async () => {
    for (const sql of [
      "select public.send_friend_request('olga')",
      `select public.accept_friend_request('${U.owner}')`,
      `select public.remove_friend('${U.owner}')`,
      'select * from public.list_friends()',
    ]) {
      await assert.rejects(as(db, null, (tx) => tx.query(sql)), (e) => isDenied(e), sql);
    }
  });
});

describe('send', () => {
  test('age gate: not confirmed cannot send', async () => {
    await db.query('update public.profiles set age_confirmed_at = null where id = $1', [U.owner]);
    await raises(send(U.owner, NAMES.friend), 'age_not_confirmed');
    assert.deepEqual(await ships(), []);
  });

  test('no username cannot send', async () => {
    await db.query('update public.profiles set username = null where id = $1', [U.owner]);
    try {
      await raises(send(U.owner, NAMES.friend), 'username_required');
    } finally {
      await db.query('update public.profiles set username = $2 where id = $1', [U.owner, NAMES.owner]);
    }
  });

  test('exact username only: unknown, prefix and wildcards are user_not_found', async () => {
    for (const n of ['nobody', 'fre', 'fred1', 'fre_', 'fr%', '%', '']) {
      await raises(send(U.owner, n), 'user_not_found');
    }
    assert.deepEqual(await ships(), []);
  });

  test('target without age confirmation is user_not_found', async () => {
    await db.query('update public.profiles set age_confirmed_at = null where id = $1', [U.friend]);
    await raises(send(U.owner, NAMES.friend), 'user_not_found');
  });

  test('blocked either way is user_not_found', async () => {
    await block(U.owner, U.blocked);
    await block(U.blocker, U.owner);
    await raises(send(U.owner, NAMES.blocked), 'user_not_found');
    await raises(send(U.owner, NAMES.blocker), 'user_not_found');
    assert.deepEqual(await ships(), []);
  });

  test('self', async () => {
    await raises(send(U.owner, NAMES.owner), 'cannot_add_self');
  });

  test('again: same answer, one row, one log row', async () => {
    assert.equal(await send(U.owner, NAMES.friend), 'outgoing');
    assert.equal(await send(U.owner, NAMES.friend), 'outgoing');
    assert.equal((await ships()).length, 1);
    assert.equal(await logged(U.owner), 1);
    await accept(U.friend, U.owner);
    assert.equal(await send(U.owner, NAMES.friend), 'friend');
    assert.equal(await send(U.friend, NAMES.owner), 'friend');
    assert.equal((await ships()).length, 1);
    assert.equal(await logged(U.owner), 1);
    assert.equal(await logged(U.friend), 0);
  });

  test('reverse pending request is accepted', async () => {
    await send(U.friend, NAMES.owner);
    assert.equal(await send(U.owner, NAMES.friend), 'friend');
    assert.deepEqual(await ships(), [{ requester_id: U.friend, addressee_id: U.owner, status: 'accepted' }]);
    assert.equal(await sees(U.owner, U.friend), true);
    assert.equal(await sees(U.friend, U.owner), true);
  });

  test('limit: 20 in 24 h, the 21st fails; cancel does not give it back; old rows expire', async () => {
    for (let i = 0; i < 20; i++) assert.equal(await send(U.owner, `user_${i}`), 'outgoing', `send ${i + 1}`);
    await raises(send(U.owner, 'user_20'), 'request_limit_daily');
    await remove(U.owner, EXTRA[0]);
    await raises(send(U.owner, 'user_20'), 'request_limit_daily');
    assert.equal((await ships()).length, 19);
    assert.equal(await send(U.stranger, 'user_20'), 'outgoing', 'the limit is per caller');
    await db.query("update private.friend_request_log set created_at = now() - interval '25 hours' where user_id = $1", [U.owner]);
    assert.equal(await send(U.owner, 'user_20'), 'outgoing');
  });

  test('deleted account leaves no log or friendship rows', async () => {
    const id = '00000000-0000-4000-8000-000000000199';
    await db.query('insert into auth.users (id) values ($1)', [id]);
    await db.query("update public.profiles set age_confirmed_at = now(), username = 'temp_one' where id = $1", [id]);
    await send(id, NAMES.owner);
    await db.query('delete from auth.users where id = $1', [id]);
    assert.equal(await logged(id), 0);
    assert.deepEqual(await ships(), []);
  });
});

describe('accept and remove', () => {
  test('only the addressee accepts', async () => {
    await send(U.owner, NAMES.friend);
    await raises(accept(U.owner, U.friend), 'request_not_found'); // requester
    await raises(accept(U.owner, U.owner), 'request_not_found');
    await raises(accept(U.stranger, U.owner), 'request_not_found');
    assert.equal((await ships())[0].status, 'pending');
  });

  test('no request: request_not_found', async () => {
    await raises(accept(U.friend, U.owner), 'request_not_found');
  });

  test('a block stops accept', async () => {
    for (const [a, b] of [[U.owner, U.friend], [U.friend, U.owner]]) {
      await db.exec('delete from public.friendships; delete from public.blocks;');
      await send(U.owner, NAMES.friend);
      await block(a, b);
      await raises(accept(U.friend, U.owner), 'request_not_found');
      assert.equal((await ships())[0].status, 'pending');
    }
  });

  for (const [name, by, other] of [['decline', U.friend, U.owner], ['cancel', U.owner, U.friend]]) {
    test(`${name} deletes the row`, async () => {
      await send(U.owner, NAMES.friend);
      await remove(by, other);
      assert.deepEqual(await ships(), []);
    });
  }

  test('a third user cannot remove a friendship of others', async () => {
    await befriend();
    await remove(U.stranger, U.owner);
    await remove(U.stranger, U.friend);
    assert.equal((await ships()).length, 1);
  });
});

describe('list_friends', () => {
  test('states per side; a stranger gets nothing', async () => {
    await befriend();
    await send(U.owner, NAMES.linkViewer);
    await send(U.blocked, NAMES.owner);
    assert.deepEqual(await list(U.owner),
      [entry('friend', 'friend'), entry('linkViewer', 'outgoing'), entry('blocked', 'incoming')].sort());
    assert.deepEqual(await list(U.friend), [entry('owner', 'friend')]);
    assert.deepEqual(await list(U.linkViewer), [entry('owner', 'incoming')]);
    assert.deepEqual(await list(U.blocked), [entry('owner', 'outgoing')]);
    assert.deepEqual(await list(U.stranger), []);
  });

  test('removed and blocked pairs are not listed', async () => {
    await befriend();
    await send(U.blocked, NAMES.owner);
    await send(U.owner, NAMES.blocker);
    await block(U.owner, U.blocked);
    await block(U.blocker, U.owner);
    await remove(U.friend, U.owner);
    for (const u of [U.owner, U.friend, U.blocked, U.blocker]) assert.deepEqual(await list(u), [], u);
  });
});
