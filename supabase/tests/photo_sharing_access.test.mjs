// T-050 share photos with friends (written first). Contract: ticket T-050 Plan,
// supabase/migrations/20261217000100_m3_photo_sharing.sql (additive only).
import { test, before, beforeEach, describe } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { PGlite } from '@electric-sql/pglite';
import { makeDb, migrationFiles, U, as, asCommit, visibleRows, tryWrite, isDenied } from './_harness.mjs';

const FILE = '20261217000100_m3_photo_sharing.sql';
const NAMES = { owner: 'olga', friend: 'fred', linkViewer: 'lina', stranger: 'sam', blocked: 'bea', blocker: 'bob' };
const pid = (n) => `00000000-0000-4000-a000-${String(n).padStart(12, '0')}`;
const mk = (n, place, visibility, owner = U.owner) => ({
  id: pid(n), owner, place, visibility, path: `${owner}/${pid(n)}.jpg`, thumb: `${owner}/${pid(n)}_t.jpg`,
});
const PLACE = mk(1, 'place:MYS', 'friends');
const PLACE_PRIVATE = mk(2, 'place:MYS', 'private');
const PEAK = mk(3, 'peak:Q1', 'friends');
const PEAK_PRIVATE = mk(4, 'peak:Q1', 'private');
const ALL = [PLACE, PLACE_PRIVATE, PEAK, PEAK_PRIVATE];
const INS = `insert into public.photos (id, user_id, place_id, path, thumb_path, bytes, thumb_bytes, width, height, caption)
  values ($1, $2, $3, $4, $5, 1000, 100, 10, 10, $6)`;
const params = (p, caption = null) => [p.id, p.owner, p.place, p.path, p.thumb, caption];

let db;
before(async () => {
  db = await makeDb();
  for (const [k, n] of Object.entries(NAMES)) {
    await db.query('update public.profiles set age_confirmed_at = now(), username = $2 where id = $1', [U[k], n]);
  }
  await db.query(`insert into storage.buckets (id, name) values ('other', 'other')`);
});

// Superuser seed: row (private by default), both objects, then the wanted visibility.
async function seed(p, caption = null) {
  await db.query(INS, params(p, caption));
  await db.query(`insert into storage.objects (bucket_id, name, owner) values ('photos', $1, $2), ('photos', $3, $2)`,
    [p.path, p.owner, p.thumb]);
  // Rejected before the migration (check visibility = 'private'): tests then fail one by one.
  await db.query('update public.photos set visibility = $2 where id = $1', [p.id, p.visibility]).catch(() => {});
}

beforeEach(async () => {
  await db.exec('delete from public.friendships; delete from public.blocks; delete from private.friend_request_log');
  await db.exec('delete from public.reports; delete from private.suspensions');
  await db.exec('delete from storage.objects; delete from public.photos');
  await db.exec('update public.profiles set hide_map = false, hide_summits = false');
  for (const p of ALL) await seed(p);
});

const call = (uid, sql, p = []) => asCommit(db, uid, async (tx) => (await tx.query(sql, p)).rows);
const send = (uid, name) => call(uid, 'select public.send_friend_request($1)', [name]);
const befriend = async () => {
  await send(U.owner, NAMES.friend);
  await call(U.friend, 'select public.accept_friend_request($1)', [U.owner]);
};
const mod = (sql, p = []) => db.transaction(async (tx) => {
  await tx.exec('set local role service_role');
  return (await tx.query(sql, p)).rows;
});
const rows = async (sql, p = []) => (await db.query(sql, p)).rows;
const reports = () => rows('select * from public.reports order by created_at');
const setHides = (uid, map, summits) =>
  call(uid, 'update public.profiles set hide_map = $2, hide_summits = $3 where id = $1', [uid, map, summits]);
const raises = (p, msg) => assert.rejects(p, (e) => {
  assert.deepEqual([e.code, e.message], ['P0001', msg]);
  return true;
});

// What `viewer` reads of the owner's photos: rows and files must agree with `want`.
async function sees(viewer, want, label = '') {
  const ids = (await visibleRows(db, viewer, 'select id from public.photos where user_id = $1', [U.owner]))
    .map((r) => r.id).sort();
  assert.deepEqual(ids, want.map((p) => p.id).sort(), `${label} rows`);
  const names = (await visibleRows(db, viewer,
    `select name from storage.objects where bucket_id = 'photos' and name like $1`, [`${U.owner}/%`]))
    .map((r) => r.name).sort();
  assert.deepEqual(names, want.flatMap((p) => [p.path, p.thumb]).sort(), `${label} files`);
}

test(`migration file ${FILE} exists`, () => {
  const names = migrationFiles().map((f) => f.split(/[\\/]/).pop());
  assert.ok(names.includes(FILE), names.join(','));
});

test('rows that exist before the migration stay private', async () => {
  const files = migrationFiles();
  const mine = files.find((f) => f.endsWith(FILE));
  assert.ok(mine, 'migration missing');
  const old = new PGlite();
  await old.exec(readFileSync(new URL('./auth_stub.sql', import.meta.url), 'utf8'));
  for (const f of files.slice(0, files.indexOf(mine))) await old.exec(readFileSync(f, 'utf8'));
  await old.query('insert into auth.users (id) values ($1)', [U.owner]);
  await old.query(INS, params(PLACE, 'old caption'));
  await old.exec(readFileSync(mine, 'utf8'));
  assert.deepEqual((await old.query('select visibility from public.photos')).rows, [{ visibility: 'private' }]);
});

describe('visibility column', () => {
  const fresh = mk(9, 'place:JPN', 'private');
  const set = 'update public.photos set visibility = $2 where id = $1';
  const stored = async (id) => (await rows('select visibility from public.photos where id = $1', [id]))[0].visibility;

  test('default is private; only private and friends are valid', async () => {
    await db.query(INS, params(fresh));
    assert.equal(await stored(fresh.id), 'private');
    await db.query(set, [fresh.id, 'friends']);
    for (const bad of ['public', 'link', '']) {
      await assert.rejects(db.query(set, [fresh.id, bad]), (e) => e.code === '23514', bad);
    }
    await assert.rejects(db.query(set, [fresh.id, null]), (e) => e.code === '23502');
  });

  test('owner switches own photo both ways', async () => {
    await call(U.owner, set, [PLACE_PRIVATE.id, 'friends']);
    assert.equal(await stored(PLACE_PRIVATE.id), 'friends');
    await call(U.owner, set, [PLACE_PRIVATE.id, 'private']);
    assert.equal(await stored(PLACE_PRIVATE.id), 'private');
  });

  test('owner updates no other column', async () => {
    for (const col of [`caption = 'x'`, 'bytes = 1', `place_id = 'place:JPN'`, `user_id = '${U.friend}'`]) {
      const r = await tryWrite(db, U.owner, `update public.photos set ${col} where id = $1`, [PLACE.id]);
      assert.ok(r.denied || r.rowCount === 0, col);
    }
  });

  test('friend, stranger and anon cannot change or delete rows or files', async () => {
    await befriend();
    for (const uid of [U.friend, U.stranger, null]) {
      for (const [sql, p] of [
        [set, [PLACE_PRIVATE.id, 'friends']], [set, [PLACE.id, 'private']],
        ['delete from public.photos where id = $1', [PLACE.id]],
        ['delete from storage.objects where name = $1', [PLACE.path]],
        ['update storage.objects set name = $2 where name = $1', [PLACE.path, `${uid}/x.jpg`]],
        [`insert into storage.objects (bucket_id, name) values ('photos', $1)`, [`${U.owner}/${pid(99)}.jpg`]],
      ]) {
        const r = await tryWrite(db, uid, sql, p);
        assert.ok(r.denied || r.rowCount === 0, `${uid} ${sql}`);
      }
    }
  });
});

describe('viewers: rows and files', () => {
  test('owner sees all', async () => {
    await sees(U.owner, ALL);
  });

  test('friend sees shared place and climb photos only', async () => {
    await befriend();
    await sees(U.friend, [PLACE, PEAK]);
  });

  test('unshare removes the access', async () => {
    await befriend();
    await sees(U.friend, [PLACE, PEAK], 'before');
    await call(U.owner, `update public.photos set visibility = 'private' where id = $1`, [PLACE.id]);
    await sees(U.friend, [PEAK], 'after');
  });

  test('the same object name in another bucket is not shared', async () => {
    await befriend();
    await db.query(`insert into storage.objects (bucket_id, name) values ('other', $1)`, [PLACE.path]);
    assert.equal((await visibleRows(db, U.friend, `select 1 from storage.objects where bucket_id = 'other'`)).length, 0);
  });

  for (const [map, summits, want] of [[true, false, [PEAK]], [false, true, [PLACE]], [true, true, []]]) {
    test(`hide_map=${map} hide_summits=${summits}`, async () => {
      await befriend();
      await setHides(U.owner, map, summits);
      await sees(U.friend, want, 'friend');
      await sees(U.owner, ALL, 'owner');
    });
  }

  test("the viewer's own hide switches change nothing", async () => {
    await befriend();
    await setHides(U.friend, true, true);
    await sees(U.friend, [PLACE, PEAK]);
  });

  test('stranger and anon', async () => {
    await befriend();
    await sees(U.stranger, [], 'stranger');
    await sees(null, [], 'anon');
  });

  test('pending request, both directions', async () => {
    await send(U.owner, NAMES.friend);
    await sees(U.friend, [], 'pending in');
    await db.exec('delete from public.friendships; delete from private.friend_request_log');
    await send(U.friend, NAMES.owner);
    await sees(U.friend, [], 'pending out');
  });

  test('removed friend', async () => {
    await befriend();
    await call(U.owner, 'select public.remove_friend($1)', [U.friend]);
    await sees(U.friend, []);
  });

  for (const [name, by, other] of [['owner blocks', U.owner, U.friend], ['viewer blocks', U.friend, U.owner]]) {
    test(`blocked: ${name}`, async () => {
      await befriend();
      await call(by, 'select public.block_user($1)', [other]);
      await sees(U.friend, []);
    });
  }

  // A block row next to a live friendship: can_view_profile must still deny.
  test('blocked while the friendship row is still there', async () => {
    await befriend();
    await db.query('insert into public.blocks (blocker_id, blocked_id) values ($1, $2)', [U.owner, U.friend]);
    await sees(U.friend, []);
  });

  for (const [name, who] of [['owner', U.owner], ['viewer', U.friend]]) {
    test(`suspended ${name}`, async () => {
      await befriend();
      await mod('select public.mod_suspend($1, $2)', [who, 'abuse']);
      await sees(U.friend, []);
    });
  }
});

describe('caption word filter', () => {
  const p = mk(9, 'place:JPN', 'private');

  for (const bad of ['porn', 'what the FUCK', 'f_u_c_k this', 'nice pukimak view']) {
    test(`client insert rejects ${JSON.stringify(bad)}`, async () => {
      await raises(as(db, U.owner, (tx) => tx.query(INS, params(p, bad))), 'caption_blocked');
    });
  }

  test('clean captions pass, also a real word that holds an exact-only word', async () => {
    for (const ok of [null, '', 'Sunset at the summit', 'My therapist said: hike more']) {
      await as(db, U.owner, (tx) => tx.query(INS, params(p, ok)));
    }
  });

  test('update of a caption is filtered too', async () => {
    const set = 'update public.photos set caption = $2 where id = $1';
    await raises(db.query(set, [PLACE.id, 'porn']), 'caption_blocked');
    await db.query(set, [PLACE.id, 'fine']);
  });

  // CEO: the trigger also fires on a visibility change, so an old caption cannot be shared unfiltered.
  test('sharing a photo with an old blocked caption is refused; unsharing still works', async () => {
    const old = (id) => db.exec(`alter table public.photos disable trigger photos_caption_guard;
      update public.photos set caption = 'porn' where id = '${id}';
      alter table public.photos enable trigger photos_caption_guard`);
    const set = 'update public.photos set visibility = $2 where id = $1';
    await old(PLACE_PRIVATE.id);
    await raises(call(U.owner, set, [PLACE_PRIVATE.id, 'friends']), 'caption_blocked');
    await old(PLACE.id); // already shared
    await call(U.owner, set, [PLACE.id, 'private']);
  });
});

describe('report a photo', () => {
  const report = (uid, photo, reason = 'inappropriate', note = null) =>
    call(uid, 'select public.report_photo($1, $2, $3)', [photo, reason, note]);

  test('rpc: definer, empty search_path, authenticated only', async () => {
    const f = (await rows(`select p.prosecdef, p.proconfig, p.proargnames,
      has_function_privilege('anon', p.oid, 'execute') anon,
      has_function_privilege('authenticated', p.oid, 'execute') auth
      from pg_proc p where p.oid = to_regprocedure('public.report_photo(uuid,text,text)')`))[0];
    assert.ok(f, 'report_photo missing');
    assert.deepEqual([f.prosecdef, f.proconfig, f.proargnames, f.anon, f.auth],
      [true, ['search_path=""'], ['photo', 'reason', 'note'], false, true]);
  });

  test('reports item_type: user and photo only', async () => {
    const add = (type) => db.query(
      `insert into public.reports (item_type, item_id, reported_user_id, reason) values ($1, 'x', $2, 'spam')`, [type, U.owner]);
    await add('user');
    await add('photo');
    await assert.rejects(add('climb'), (e) => e.code === '23514');
  });

  test('stored for the owner; no block, the friendship stays', async () => {
    await befriend();
    await report(U.friend, PLACE.id, 'harassment', 'rude');
    const [r, ...more] = await reports();
    assert.equal(more.length, 0);
    assert.deepEqual(
      [r.reporter_id, r.item_type, r.item_id, r.reported_user_id, r.reported_username, r.reason, r.note, r.status],
      [U.friend, 'photo', PLACE.id, U.owner, NAMES.owner, 'harassment', 'rude', 'open']);
    assert.equal((await rows('select 1 from public.blocks')).length, 0);
    await sees(U.friend, [PLACE, PEAK]);
  });

  test('open duplicate is stored once', async () => {
    await befriend();
    await report(U.friend, PLACE.id);
    await report(U.friend, PLACE.id, 'spam');
    assert.equal((await reports()).length, 1);
  });

  test('invisible, hidden, own and unknown photo: photo_not_found, nothing stored', async () => {
    await befriend();
    await raises(report(U.friend, PLACE_PRIVATE.id), 'photo_not_found');
    await raises(report(U.stranger, PLACE.id), 'photo_not_found');
    await raises(report(U.owner, PLACE.id), 'photo_not_found');
    await raises(report(U.friend, pid(999)), 'photo_not_found');
    await setHides(U.owner, true, false);
    await raises(report(U.friend, PLACE.id), 'photo_not_found');
    assert.deepEqual(await reports(), []);
  });

  test('anon is denied; bad reason and long note are rejected', async () => {
    await befriend();
    await assert.rejects(as(db, null, (tx) => tx.query(`select public.report_photo('${PLACE.id}', 'spam')`)), (e) => isDenied(e));
    await assert.rejects(report(U.friend, PLACE.id, 'rude'), (e) => e.code === '23514');
    await assert.rejects(report(U.friend, PLACE.id, 'spam', 'x'.repeat(501)), (e) => e.code === '23514');
  });

  test('limit: 10 reports in 24 h, the 11th fails', async () => {
    await befriend();
    const extra = [];
    for (const [i, c] of ['AAA', 'BBB', 'CCC', 'DDD', 'EEE', 'FFF', 'GGG', 'HHH', 'III'].entries()) {
      extra.push(mk(20 + i, `place:${c}`, 'friends'));
      await seed(extra[i]);
    }
    const ten = [PEAK, ...extra];
    for (const p of ten) await report(U.friend, p.id);
    await raises(report(U.friend, PLACE.id), 'report_limit_daily');
    await report(U.friend, PEAK.id); // open duplicate: no new row, no error
    assert.equal((await reports()).length, 10);
    await db.exec(`update public.reports set created_at = now() - interval '25 hours'`);
    await report(U.friend, PLACE.id);
  });

  test('export_social lists the photo report of the caller', async () => {
    await befriend();
    await report(U.friend, PLACE.id);
    const j = (await call(U.friend, 'select public.export_social() j'))[0].j;
    assert.deepEqual(j.reports_made.map((r) => r.item_type), ['photo']);
  });

  describe('mod_remove_content photo', () => {
    const remove = (id = PLACE.id) => mod('select public.mod_remove_content($1, $2)', ['photo', id]);
    const row = () => rows('select 1 from public.photos where id = $1', [PLACE.id]);
    const dropObject = (name) => db.query(`delete from storage.objects where bucket_id = 'photos' and name = $1`, [name]);
    beforeEach(async () => {
      await befriend();
      await report(U.friend, PLACE.id);
    });

    test('objects present (full or thumb): objects_present, row and report unchanged', async () => {
      await raises(remove(), 'objects_present');
      await dropObject(PLACE.path);
      await raises(remove(), 'objects_present');
      assert.equal((await row()).length, 1);
      assert.equal((await reports())[0].status, 'open');
    });

    test('objects gone: row deleted, report actioned, other photos stay', async () => {
      await dropObject(PLACE.path);
      await dropObject(PLACE.thumb);
      await remove();
      assert.equal((await row()).length, 0);
      assert.equal((await reports())[0].status, 'actioned');
      assert.equal((await rows('select 1 from public.photos')).length, 3);
    });

    test('owner deleted the photo first: the report can still be actioned', async () => {
      await dropObject(PLACE.path);
      await dropObject(PLACE.thumb);
      await db.query('delete from public.photos where id = $1', [PLACE.id]);
      await remove();
      assert.equal((await reports())[0].status, 'actioned');
    });

    test('authenticated and anon cannot call it', async () => {
      for (const uid of [U.owner, U.friend, null]) {
        await assert.rejects(as(db, uid, (tx) => tx.query(`select public.mod_remove_content('photo', '${PLACE.id}')`)),
          (e) => isDenied(e), String(uid));
      }
    });
  });
});
