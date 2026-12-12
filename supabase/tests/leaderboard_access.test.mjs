// T-052 leaderboard rpc (written first). Contract: ticket T-052 Plan,
// supabase/migrations/20261218000100_m3_leaderboard.sql.
import { test, before, beforeEach, describe } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { makeDb, migrationFiles, U, as, asCommit, isDenied } from './_harness.mjs';

// owner = caller, friend + linkViewer = accepted friends, blocked = pending, blocker = declined.
const NAMES = { owner: 'olga', friend: 'fred', linkViewer: 'lina', stranger: 'sam', blocked: 'bea', blocker: 'bob' };
const climbId = (n) => `00000000-0000-4000-9000-0000000000${String(n).padStart(2, '0')}`;

let db;
let climbs = 0;
before(async () => {
  db = await makeDb();
  for (const [k, n] of Object.entries(NAMES)) {
    await db.query('update public.profiles set age_confirmed_at = now(), username = $2 where id = $1', [U[k], n]);
  }
  const place = (uid, c, status, deleted = null) => db.query(
    `insert into public.place_statuses (user_id, id, country_id, status, deleted_at)
     values ($1, $2, $3, $4, $5)`, [uid, `place:${c}`, c, status, deleted]);
  const climb = (uid, peak, deleted = null) => db.query(
    'insert into public.climbs (user_id, id, peak_id, year, deleted_at) values ($1, $2, $3, 2002, $4)',
    [uid, climbId(++climbs), peak, deleted]);
  const gone = new Date().toISOString();

  // friend: 3 countries (MYS, SGP, TWN), 2 summits (Q1 twice, Q2).
  await place(U.friend, 'MYS', 'been');
  await place(U.friend, 'SGP', 'lived');
  await place(U.friend, 'TWN', 'been');
  await place(U.friend, 'FRA', 'wishlist');
  await place(U.friend, 'JPN', 'been', gone);
  for (const c of ['ATA', 'CYN', 'SOL', 'IOA', 'ATC']) await place(U.friend, c, 'been');
  await climb(U.friend, 'peak:Q1');
  await climb(U.friend, 'peak:Q1');
  await climb(U.friend, 'peak:Q2');
  await climb(U.friend, 'peak:Q3', gone);
  await db.query('insert into public.peak_wishlist (user_id, peak_id) values ($1, $2)', [U.friend, 'peak:Q9']);
  // owner: 1 country, 1 summit. linkViewer: nothing (zeros).
  await place(U.owner, 'FRA', 'been');
  await climb(U.owner, 'peak:Q1');
  // Others have data too: it must never show.
  for (const uid of [U.stranger, U.blocked, U.blocker]) {
    await place(uid, 'MYS', 'been');
    await climb(uid, 'peak:Q1');
  }
});

const call = (uid, sql, params = []) => asCommit(db, uid, async (tx) => (await tx.query(sql, params)).rows);
const befriend = async (a, b, bName) => {
  await call(a, 'select public.send_friend_request($1)', [bName]);
  await call(b, 'select public.accept_friend_request($1)', [a]);
};
const board = async (uid) => (await call(uid, 'select * from public.leaderboard()'))
  .sort((a, b) => a.username.localeCompare(b.username));
const names = async (uid) => (await board(uid)).map((r) => r.username);
const row = (k, countries, summits) => ({ user_id: U[k], username: NAMES[k], countries, summits });
const mod = (sql, params) => db.transaction(async (tx) => {
  await tx.exec('set local role service_role');
  await tx.query(sql, params);
});
const setHides = (uid, map, summits) =>
  call(uid, 'update public.profiles set hide_map = $2, hide_summits = $3 where id = $1', [uid, map, summits]);

beforeEach(async () => {
  await db.exec('delete from public.friendships; delete from public.blocks; delete from private.friend_request_log');
  await db.exec('delete from public.reports; delete from private.suspensions');
  await db.exec('update public.profiles set hide_map = false, hide_summits = false');
  await db.query('update public.profiles set username = $2 where id = $1', [U.friend, NAMES.friend]);
  await befriend(U.owner, U.friend, NAMES.friend);
  await befriend(U.linkViewer, U.owner, NAMES.owner); // other request direction
  await call(U.owner, 'select public.send_friend_request($1)', [NAMES.blocked]); // stays pending
  await call(U.blocker, 'select public.send_friend_request($1)', [NAMES.owner]);
  await call(U.owner, 'select public.remove_friend($1)', [U.blocker]); // declined
  await befriend(U.friend, U.stranger, NAMES.stranger); // friend of a friend
});

test('migration file _m3_leaderboard.sql exists', () => {
  const files = migrationFiles().map((f) => f.split(/[\\/]/).pop());
  assert.ok(files.includes('20261218000100_m3_leaderboard.sql'), files.join(','));
});

test('rpc: definer, empty search_path, result columns, authenticated only', async () => {
  const r = (await db.query(`select p.prosecdef, p.proconfig, pg_get_function_result(p.oid) result,
    has_function_privilege('anon', p.oid, 'execute') anon,
    has_function_privilege('authenticated', p.oid, 'execute') auth
    from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = 'leaderboard'`)).rows;
  assert.equal(r.length, 1, 'one public.leaderboard');
  assert.deepEqual([r[0].prosecdef, r[0].proconfig, r[0].result, r[0].anon, r[0].auth], [
    true, ['search_path=""'], 'TABLE(user_id uuid, username text, countries integer, summits integer)', false, true,
  ]);
  await assert.rejects(as(db, null, (tx) => tx.query('select * from public.leaderboard()')), (e) => isDenied(e));
});

describe('rows', () => {
  test('self and accepted friends only: not stranger, pending, declined, friend of friend', async () => {
    assert.deepEqual(await board(U.owner), [row('friend', 3, 2), row('linkViewer', 0, 0), row('owner', 1, 1)]);
  });

  test('the pending, declined and unrelated users see only themselves', async () => {
    assert.deepEqual(await names(U.blocked), ['bea']);
    assert.deepEqual(await names(U.blocker), ['bob']);
  });

  test('removed friend', async () => {
    await call(U.friend, 'select public.remove_friend($1)', [U.owner]);
    assert.deepEqual(await names(U.owner), ['lina', 'olga']);
    assert.deepEqual(await names(U.friend), ['fred', 'sam']);
  });

  for (const [name, by, other] of [['caller blocks', U.owner, U.friend], ['friend blocks', U.friend, U.owner]]) {
    test(`blocked: ${name}`, async () => {
      await call(by, 'select public.block_user($1)', [other]);
      assert.deepEqual(await names(U.owner), ['lina', 'olga']);
      assert.deepEqual(await names(U.friend), ['fred', 'sam']);
    });
  }

  test('suspended friend is not listed', async () => {
    await mod('select public.mod_suspend($1, $2)', [U.friend, 'abuse']);
    assert.deepEqual(await names(U.owner), ['lina', 'olga']);
  });

  test('suspended caller gets no rows, not even the own one', async () => {
    await mod('select public.mod_suspend($1, $2)', [U.owner, 'abuse']);
    assert.deepEqual(await board(U.owner), []);
  });

  test('a friend with no username is not listed', async () => {
    await db.query('update public.profiles set username = null where id = $1', [U.friend]);
    assert.deepEqual(await names(U.owner), ['lina', 'olga']);
  });
});

test('every code in the app asset marked been: only the counts_by_default ones count', async () => {
  const all = JSON.parse(readFileSync(new URL('../../assets/geo/countries.v1.json', import.meta.url)));
  const expected = all.filter((c) => c.counts_by_default).length;
  assert.equal(expected, 197);
  try {
    await db.query(`insert into public.place_statuses (user_id, id, country_id, status)
      select $1, 'place:' || c, c, 'been' from unnest($2::text[]) c`, [U.linkViewer, all.map((c) => c.iso3)]);
    assert.equal((await board(U.linkViewer)).find((r) => r.user_id === U.linkViewer).countries, expected);
  } finally {
    await db.query('delete from public.place_statuses where user_id = $1', [U.linkViewer]);
  }
});

describe('hide switches', () => {
  for (const [map, summits] of [[true, false], [false, true], [true, true]]) {
    test(`friend hide_map=${map} hide_summits=${summits}: null for others, numbers on the own row`, async () => {
      await setHides(U.friend, map, summits);
      const of = async (uid) => (await board(uid)).find((r) => r.user_id === U.friend);
      assert.deepEqual(await of(U.owner), row('friend', map ? null : 3, summits ? null : 2));
      assert.deepEqual(await of(U.friend), row('friend', 3, 2));
    });
  }

  test('own switches do not change the friends\' numbers', async () => {
    await setHides(U.owner, true, true);
    assert.deepEqual(await board(U.owner), [row('friend', 3, 2), row('linkViewer', 0, 0), row('owner', 1, 1)]);
  });
});
