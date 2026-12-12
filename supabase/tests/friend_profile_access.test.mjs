// T-048 friend_profile rpc and hide switches (written first). Contract: ticket T-048 Plan,
// supabase/migrations/20261216000100_m3_friend_profile.sql.
import { test, before, beforeEach, describe } from 'node:test';
import assert from 'node:assert/strict';
import { makeDb, migrationFiles, U, as, asCommit, visibleRows, tryWrite, isDenied } from './_harness.mjs';

const NAMES = { owner: 'olga', friend: 'fred', linkViewer: 'lina', stranger: 'sam', blocked: 'bea', blocker: 'bob' };
const climbId = (n) => `00000000-0000-4000-9000-00000000000${n}`;
const DATA = ['public.place_statuses', 'public.climbs', 'public.peak_wishlist'];

let db;
before(async () => {
  db = await makeDb();
  for (const [k, n] of Object.entries(NAMES)) {
    await db.query('update public.profiles set age_confirmed_at = now(), username = $2 where id = $1', [U[k], n]);
  }
  const place = (c, status, deleted = null) => db.query(
    `insert into public.place_statuses (user_id, id, country_id, status, year, visit_count, notes, deleted_at)
     values ($1, $2, $3, $4, 2001, 7, 'secret note', $5)`, [U.owner, `place:${c}`, c, status, deleted]);
  await place('MYS', 'been');
  await place('SGP', 'lived');
  await place('FRA', 'wishlist');
  await place('JPN', 'been', new Date().toISOString());
  const climb = (n, peak, deleted = null) => db.query(
    `insert into public.climbs (user_id, id, peak_id, year, route, partners, notes, deleted_at)
     values ($1, $2, $3, 2002, 'secret route', 'secret partner', 'secret note', $4)`, [U.owner, climbId(n), peak, deleted]);
  await climb(1, 'peak:Q1');
  await climb(2, 'peak:Q1');
  await climb(3, 'peak:Q2');
  await climb(4, 'peak:Q3', new Date().toISOString());
  const wish = (peak, deleted = null) => db.query(
    'insert into public.peak_wishlist (user_id, peak_id, deleted_at) values ($1, $2, $3)', [U.owner, peak, deleted]);
  await wish('peak:Q4');
  await wish('peak:Q5', new Date().toISOString());
});
beforeEach(async () => {
  await db.exec('delete from public.friendships; delete from public.blocks; delete from private.friend_request_log');
  await db.exec('delete from public.reports; delete from private.suspensions');
  await db.exec('update public.profiles set hide_map = false, hide_summits = false').catch(() => {}); // before the migration
  await db.query('update public.profiles set username = $2 where id = $1', [U.friend, NAMES.friend]);
});

const call = (uid, sql, params = []) => asCommit(db, uid, async (tx) => (await tx.query(sql, params)).rows);
const send = (uid, name) => call(uid, 'select public.send_friend_request($1)', [name]);
const befriend = async () => {
  await send(U.owner, NAMES.friend);
  await call(U.friend, 'select public.accept_friend_request($1)', [U.owner]);
};
const profile = async (viewer, owner) => (await call(viewer, 'select public.friend_profile($1) j', [owner]))[0].j;
const denied = (viewer, owner, label) => assert.rejects(profile(viewer, owner), (e) => {
  assert.deepEqual([e.code, e.message], ['P0001', 'profile_not_found'], label);
  return true;
});
const mod = (sql, params) => db.transaction(async (tx) => {
  await tx.exec('set local role service_role');
  await tx.query(sql, params);
});
const sorted = (j) => ({
  ...j,
  countries: j.countries && j.countries.map((c) => `${c.country_id}:${c.status}`).sort(),
  summits: j.summits && [...j.summits].sort(),
});
const FULL = {
  username: 'olga',
  countries: ['FRA:wishlist', 'MYS:been', 'SGP:lived'],
  summits: ['peak:Q1', 'peak:Q2'],
  wishlist: ['peak:Q4'],
};

test('migration file _m3_friend_profile.sql exists', () => {
  const names = migrationFiles().map((f) => f.split(/[\\/]/).pop());
  assert.ok(names.includes('20261216000100_m3_friend_profile.sql'), names.join(','));
});

test('rpc: definer, empty search_path, authenticated only, argument "owner"', async () => {
  const f = (await db.query(`select p.prosecdef, p.proconfig, p.proargnames,
    has_function_privilege('anon', p.oid, 'execute') anon,
    has_function_privilege('authenticated', p.oid, 'execute') auth
    from pg_proc p where p.oid = 'public.friend_profile(uuid)'::regprocedure`)).rows[0];
  assert.deepEqual([f.prosecdef, f.proconfig, f.proargnames, f.anon, f.auth],
    [true, ['search_path=""'], ['owner'], false, true]);
  await assert.rejects(as(db, null, (tx) => tx.query(`select public.friend_profile('${U.owner}')`)), (e) => isDenied(e));
});

describe('viewers', () => {
  test('friend: exact keys, status only, soft-deleted rows out, no private text', async () => {
    await befriend();
    const j = await profile(U.friend, U.owner);
    assert.deepEqual(Object.keys(j).sort(), ['countries', 'summits', 'username', 'wishlist']);
    for (const c of j.countries) assert.deepEqual(Object.keys(c).sort(), ['country_id', 'status']);
    assert.deepEqual(sorted(j), FULL);
    assert.doesNotMatch(JSON.stringify(j), /secret|2001|2002/);
  });

  test('friend in the other direction: no data gives empty lists, not null', async () => {
    await befriend();
    assert.deepEqual(await profile(U.owner, U.friend), { username: 'fred', countries: [], summits: [], wishlist: [] });
  });

  test('self sees own profile', async () => {
    assert.deepEqual(sorted(await profile(U.owner, U.owner)), FULL);
  });

  test('stranger and unknown id', async () => {
    await denied(U.stranger, U.owner, 'stranger');
    await denied(U.stranger, '00000000-0000-4000-8000-0000000009ff', 'unknown');
  });

  test('pending request, both directions', async () => {
    await send(U.owner, NAMES.friend);
    await denied(U.friend, U.owner, 'pending in');
    await denied(U.owner, U.friend, 'pending out');
  });

  test('removed friend', async () => {
    await befriend();
    await call(U.owner, 'select public.remove_friend($1)', [U.friend]);
    await denied(U.friend, U.owner, 'removed');
    await denied(U.owner, U.friend, 'remover');
  });

  for (const [name, by, other] of [['owner blocks', U.owner, U.friend], ['viewer blocks', U.friend, U.owner]]) {
    test(`blocked: ${name}`, async () => {
      await befriend();
      await call(by, 'select public.block_user($1)', [other]);
      await denied(U.friend, U.owner, name);
      await denied(U.owner, U.friend, name);
    });
  }

  for (const [name, who] of [['owner', U.owner], ['viewer', U.friend]]) {
    test(`suspended ${name}`, async () => {
      await befriend();
      await mod('select public.mod_suspend($1, $2)', [who, 'abuse']);
      await denied(U.friend, U.owner, name);
    });
  }
});

test('no username on either side: a friend is denied, self still reads', async () => {
  await befriend();
  for (const uid of [U.owner, U.friend]) {
    await mod('select public.mod_remove_content($1, $2)', ['user', uid]);
    await denied(U.friend, U.owner, uid);
    await denied(U.owner, U.friend, uid);
    assert.ok(await profile(uid, uid));
    // Restore: the removed name is now a blocked word.
    await db.exec('delete from private.blocked_words where word in (\'olga\', \'fred\')');
    await db.query('update public.profiles set username = $2 where id = $1', [uid, uid === U.owner ? NAMES.owner : NAMES.friend]);
  }
  assert.ok(await profile(U.friend, U.owner));
});

describe('hide switches', () => {
  const setHides = (uid, map, summits) =>
    call(uid, 'update public.profiles set hide_map = $2, hide_summits = $3 where id = $1', [uid, map, summits]);

  for (const [map, summits] of [[true, false], [false, true], [true, true]]) {
    test(`hide_map=${map} hide_summits=${summits}`, async () => {
      await befriend();
      await setHides(U.owner, map, summits);
      assert.deepEqual(sorted(await profile(U.friend, U.owner)), {
        username: 'olga',
        countries: map ? null : FULL.countries,
        summits: summits ? null : FULL.summits,
        wishlist: summits ? null : FULL.wishlist,
      });
    });
  }

  test('not null, default false', async () => {
    const r = (await db.query(`select column_name c, is_nullable n, column_default d from information_schema.columns
      where table_name = 'profiles' and column_name like 'hide\\_%' order by 1`)).rows;
    assert.deepEqual(r.map((x) => [x.c, x.n, x.d]), [['hide_map', 'NO', 'false'], ['hide_summits', 'NO', 'false']]);
  });

  test('a user writes only own flags', async () => {
    await befriend();
    for (const uid of [U.friend, U.stranger, null]) {
      const r = await tryWrite(db, uid, 'update public.profiles set hide_map = true, hide_summits = true where id = $1', [U.owner]);
      assert.ok(r.denied || r.rowCount === 0, `${uid}`);
    }
    const own = await tryWrite(db, U.owner, 'update public.profiles set hide_map = true where id = $1', [U.owner]);
    assert.deepEqual(own, { denied: false, rowCount: 1 });
  });

  test('export_social has the caller\'s own switches', async () => {
    await befriend();
    await setHides(U.owner, true, false);
    const exported = async (uid) => {
      const j = (await call(uid, 'select public.export_social() j'))[0].j;
      return [j.hide_map, j.hide_summits];
    };
    assert.deepEqual(await exported(U.owner), [true, false]);
    assert.deepEqual(await exported(U.friend), [false, false]);
  });

  test('export_social has the caller\'s own age_confirmed_at', async () => {
    const want = (await db.query('select to_jsonb(age_confirmed_at) t from public.profiles where id = $1', [U.owner])).rows[0].t;
    const j = (await call(U.owner, 'select public.export_social() j'))[0].j;
    assert.ok(want);
    assert.equal(j.age_confirmed_at, want);
  });

  test('a friend reads no profile row, only the own one', async () => {
    await befriend();
    const sel = 'select * from public.profiles where id = $1';
    assert.equal((await visibleRows(db, U.friend, sel, [U.owner])).length, 0);
    assert.equal((await visibleRows(db, U.friend, sel, [U.friend])).length, 1);
  });

  test('a friend still reads 0 rows from the data tables', async () => {
    await befriend();
    for (const t of DATA) {
      assert.equal((await visibleRows(db, U.friend, `select * from ${t} where user_id = $1`, [U.owner])).length, 0, t);
      assert.ok((await visibleRows(db, U.owner, `select * from ${t} where user_id = $1`, [U.owner])).length > 0, t);
    }
  });
});
