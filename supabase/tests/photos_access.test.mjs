// T-012 photos: owner-only rows, plan limits (trigger), private bucket, storage.objects policies.
// Contract (T-012 Plan): supabase/migrations/20261205000100_m1_photos.sql
//   public.photos(id uuid, user_id default auth.uid(), place_id '^place:[A-Z]{3}$', path = uid/id.jpg,
//     thumb_path = uid/id_t.jpg, bytes, thumb_bytes, width, height, caption <= 500, visibility = 'private', created_at)
//   RLS: owner select/insert/delete; no update; no anon.
//   trigger private.photos_limit: P0001 photo_limit_total / photo_limit_place / photo_too_large, limit in HINT.
//   bucket 'photos': private, 409600 B, image/jpeg. objects: select/delete own folder; insert needs a photos row.
import { test, before, describe } from 'node:test';
import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import { makeDb, U, as, visibleRows, tryWrite, isDenied } from './_harness.mjs';

const INS = `insert into public.photos (id, user_id, place_id, path, thumb_path, bytes, thumb_bytes, width, height, visibility)
  values ($1, $2, $3, $4, $5, $6, 1000, 1600, 1200, 'private')`;

function photo(uid, place = 'place:MYS', bytes = 100000, id = randomUUID()) {
  return { id, params: [id, uid, place, `${uid}/${id}.jpg`, `${uid}/${id}_t.jpg`, bytes] };
}

// Insert one photo row as a client role inside tx.
const addRow = (tx, p) => tx.query(INS, p.params);
const addObj = (tx, uid, name) =>
  tx.query(`insert into storage.objects (bucket_id, name, owner) values ('photos', $1, $2)`, [name, uid]);

// A rejected write: RLS / permission error or a check violation.
async function assertBlocked(promise, msg) {
  await assert.rejects(promise, (e) => isDenied(e) || e?.code === '23514' || e?.code === '23502', msg);
}

async function assertLimit(promise, name, limit) {
  await assert.rejects(promise, (e) => {
    assert.equal(e?.code, 'P0001', `code for ${name}: ${e?.code} ${e?.message}`);
    assert.match(e.message, new RegExp(name));
    assert.match(String(e.hint ?? ''), new RegExp(`\\b${limit}\\b`), `limit ${limit} in HINT, got ${e.hint}`);
    return true;
  });
}

describe('photos rows', () => {
  let db, mine;
  before(async () => {
    db = await makeDb();
    mine = photo(U.owner);
    await addRow(db, mine); // superuser seed
    await db.query(`insert into storage.objects (bucket_id, name, owner) values ('photos', $1, $2), ('photos', $3, $2)`,
      [mine.params[3], U.owner, mine.params[4]]);
  });

  test('photos table has RLS on', async () => {
    const r = await db.query(`select relrowsecurity from pg_class where oid = 'public.photos'::regclass`);
    assert.equal(r.rows[0].relrowsecurity, true);
  });

  test('owner inserts and reads own photo', async () => {
    await as(db, U.owner, async (tx) => {
      const p = photo(U.owner, 'place:JPN');
      await addRow(tx, p);
      const r = await tx.query('select id from public.photos order by created_at');
      assert.equal(r.rows.length, 2);
    });
  });

  test('user_id defaults to auth.uid()', async () => {
    await as(db, U.owner, async (tx) => {
      const id = randomUUID();
      await tx.query(`insert into public.photos (id, place_id, path, thumb_path, bytes, thumb_bytes, width, height, visibility)
        values ($1, 'place:JPN', $2, $3, 1000, 100, 10, 10, 'private')`, [id, `${U.owner}/${id}.jpg`, `${U.owner}/${id}_t.jpg`]);
      const r = await tx.query('select user_id from public.photos where id = $1', [id]);
      assert.equal(r.rows[0].user_id, U.owner);
    });
  });

  for (const [name, uid] of [['friend', U.friend], ['stranger', U.stranger], ['signed-out user', null]]) {
    test(`${name} reads 0 owner photos`, async () => {
      assert.equal((await visibleRows(db, uid, 'select * from public.photos')).length, 0);
    });
  }

  test('owner cannot insert a photo for another user_id', async () => {
    const p = photo(U.stranger);
    await assertBlocked(as(db, U.owner, (tx) => addRow(tx, p)));
  });

  test('owner cannot insert a photo with a path outside the own folder', async () => {
    const id = randomUUID();
    const bad = [id, U.owner, 'place:MYS', `${U.stranger}/${id}.jpg`, `${U.owner}/${id}_t.jpg`, 1000];
    await assertBlocked(as(db, U.owner, (tx) => tx.query(INS, bad)), 'full path in another folder');
    const bad2 = [id, U.owner, 'place:MYS', `${U.owner}/${id}.jpg`, `${U.owner}/other_t.jpg`, 1000];
    await assertBlocked(as(db, U.owner, (tx) => tx.query(INS, bad2)), 'thumb path not id_t.jpg');
  });

  test('bad place_id, visibility or caption is rejected', async () => {
    await assertBlocked(as(db, U.owner, (tx) => addRow(tx, photo(U.owner, 'place:mys'))), 'place_id format');
    const p = photo(U.owner);
    await assertBlocked(as(db, U.owner, (tx) =>
      tx.query(INS.replace(`'private')`, `'public')`), p.params)), 'visibility must be private');
    const c = photo(U.owner);
    await assertBlocked(as(db, U.owner, (tx) => tx.query(
      `insert into public.photos (id, user_id, place_id, path, thumb_path, bytes, thumb_bytes, width, height, visibility, caption)
       values ($1, $2, $3, $4, $5, $6, 1000, 10, 10, 'private', $7)`, [...c.params, 'x'.repeat(501)])), 'caption > 500');
  });

  test('signed-out user cannot insert a photo', async () => {
    const r = await tryWrite(db, null, INS, photo(U.owner).params);
    assert.ok(r.denied);
  });

  test('owner cannot update a photo (no update policy)', async () => {
    const r = await tryWrite(db, U.owner, `update public.photos set bytes = 1 where id = $1`, [mine.id]);
    assert.ok(r.denied || r.rowCount === 0);
    const still = await db.query('select bytes from public.photos where id = $1', [mine.id]);
    assert.equal(still.rows[0].bytes, 100000);
  });

  test('stranger cannot delete owner photo; owner can', async () => {
    const r = await tryWrite(db, U.stranger, 'delete from public.photos where id = $1', [mine.id]);
    assert.ok(r.denied || r.rowCount === 0);
    await as(db, U.owner, async (tx) => {
      await tx.query('delete from storage.objects where name in ($1, $2)', [mine.params[3], mine.params[4]]);
      const d = await tx.query('delete from public.photos where id = $1', [mine.id]);
      assert.equal(d.affectedRows, 1);
    });
  });

  test('row delete with objects present is denied; after the objects are removed it works', async () => {
    const p = photo(U.owner, 'place:FRA');
    await addRow(db, p);
    await db.query(`insert into storage.objects (bucket_id, name, owner) values ('photos', $1, $2), ('photos', $3, $2)`,
      [p.params[3], U.owner, p.params[4]]);
    await as(db, U.owner, async (tx) => {
      assert.equal((await tx.query('delete from public.photos where id = $1', [p.id])).affectedRows, 0, 'objects present');
      await tx.query('delete from storage.objects where name = $1', [p.params[3]]);
      assert.equal((await tx.query('delete from public.photos where id = $1', [p.id])).affectedRows, 0, 'thumb still present');
      await tx.query('delete from storage.objects where name = $1', [p.params[4]]);
      assert.equal((await tx.query('delete from public.photos where id = $1', [p.id])).affectedRows, 1);
    });
  });

  test('photo rows go when the user is deleted (cascade)', async () => {
    await db.transaction(async (tx) => {
      await tx.query('delete from auth.users where id = $1', [U.owner]);
      const r = await tx.query('select 1 from public.photos where user_id = $1', [U.owner]);
      assert.equal(r.rows.length, 0);
      await tx.rollback();
    });
  });
});

describe('photo limits (trigger)', () => {
  let db;
  before(async () => {
    db = await makeDb();
    await db.query(`update public.plan_limits set photos_total = 2, photos_per_place = 1 where plan = 'free'`);
    await db.query(`update public.plan_limits set photos_total = 5, photos_per_place = 5 where plan = 'premium'`);
    await db.query(`insert into public.entitlements (user_id, plan, expires_at) values
      ($1, 'premium', now() - interval '1 day'), ($2, 'premium', now() + interval '30 days')`, [U.friend, U.linkViewer]);
  });

  test('place limit 1 -> photo_limit_place', async () => {
    await assertLimit(as(db, U.owner, async (tx) => {
      await addRow(tx, photo(U.owner, 'place:MYS'));
      await addRow(tx, photo(U.owner, 'place:MYS'));
    }), 'photo_limit_place', 1);
  });

  test('total limit 2 -> photo_limit_total', async () => {
    await assertLimit(as(db, U.owner, async (tx) => {
      await addRow(tx, photo(U.owner, 'place:MYS'));
      await addRow(tx, photo(U.owner, 'place:JPN'));
      await addRow(tx, photo(U.owner, 'place:THA'));
    }), 'photo_limit_total', 2);
  });

  test('under the limits: insert ok', async () => {
    await as(db, U.owner, async (tx) => {
      await addRow(tx, photo(U.owner, 'place:MYS'));
      await addRow(tx, photo(U.owner, 'place:JPN'));
    });
  });

  test('bytes 409601 -> photo_too_large; 409600 ok', async () => {
    await assertLimit(as(db, U.owner, (tx) => addRow(tx, photo(U.owner, 'place:MYS', 409601))), 'photo_too_large', 409600);
    await as(db, U.owner, (tx) => addRow(tx, photo(U.owner, 'place:MYS', 409600)));
  });

  test('other users do not count toward my limits', async () => {
    await as(db, U.owner, async (tx) => {
      await tx.exec('reset role');
      await addRow(tx, photo(U.stranger, 'place:MYS'));
      await addRow(tx, photo(U.stranger, 'place:JPN'));
      await tx.exec('set local role authenticated');
      await addRow(tx, photo(U.owner, 'place:MYS'));
    });
  });

  test('expired premium -> free limits', async () => {
    await assertLimit(as(db, U.friend, async (tx) => {
      await addRow(tx, photo(U.friend, 'place:MYS'));
      await addRow(tx, photo(U.friend, 'place:MYS'));
    }), 'photo_limit_place', 1);
  });

  test('missing entitlements row -> free limits', async () => {
    const r = await db.query('select 1 from public.entitlements where user_id = $1', [U.stranger]);
    assert.equal(r.rows.length, 0);
    await assertLimit(as(db, U.stranger, async (tx) => {
      await addRow(tx, photo(U.stranger, 'place:MYS'));
      await addRow(tx, photo(U.stranger, 'place:MYS'));
    }), 'photo_limit_place', 1);
  });

  test('active premium -> premium limits', async () => {
    await as(db, U.linkViewer, async (tx) => {
      await addRow(tx, photo(U.linkViewer, 'place:MYS'));
      await addRow(tx, photo(U.linkViewer, 'place:MYS'));
      await addRow(tx, photo(U.linkViewer, 'place:MYS'));
    });
  });
});

describe('photos bucket and storage.objects', () => {
  let db, mine;
  before(async () => {
    db = await makeDb();
    mine = photo(U.owner);
    await addRow(db, mine);
    await db.query(`insert into storage.objects (bucket_id, name, owner) values ('photos', $1, $2), ('photos', $3, $2)`,
      [mine.params[3], U.owner, mine.params[4]]);
  });

  test('bucket photos: private, 409600 B, image/jpeg only', async () => {
    const r = await db.query(`select public, file_size_limit, allowed_mime_types from storage.buckets where id = 'photos'`);
    assert.equal(r.rows.length, 1, 'bucket photos missing');
    assert.equal(r.rows[0].public, false);
    assert.equal(Number(r.rows[0].file_size_limit), 409600);
    assert.deepEqual(r.rows[0].allowed_mime_types, ['image/jpeg']);
  });

  test('migration keeps RLS on storage.objects', async () => {
    const r = await db.query(`select relrowsecurity from pg_class where oid = 'storage.objects'::regclass`);
    assert.equal(r.rows[0].relrowsecurity, true);
  });

  test('owner uploads full + thumb under own prefix with a photos row', async () => {
    await as(db, U.owner, async (tx) => {
      const p = photo(U.owner, 'place:JPN');
      await addRow(tx, p);
      await addObj(tx, U.owner, p.params[4]);
      await addObj(tx, U.owner, p.params[3]);
    });
  });

  test('upload under own prefix without a photos row is denied', async () => {
    const id = randomUUID();
    const r = await tryWrite(db, U.owner, `insert into storage.objects (bucket_id, name, owner) values ('photos', $1, $2)`,
      [`${U.owner}/${id}.jpg`, U.owner]);
    assert.ok(r.denied, 'no row -> no upload');
  });

  test('upload into another user folder is denied', async () => {
    const r = await tryWrite(db, U.stranger, `insert into storage.objects (bucket_id, name, owner) values ('photos', $1, $2)`,
      [mine.params[3], U.stranger]);
    assert.ok(r.denied);
  });

  test('signed-out user cannot upload', async () => {
    const r = await tryWrite(db, null, `insert into storage.objects (bucket_id, name, owner) values ('photos', $1, null)`,
      [`${U.owner}/${randomUUID()}.jpg`]);
    assert.ok(r.denied);
  });

  test('owner reads own objects', async () => {
    assert.equal((await visibleRows(db, U.owner, `select name from storage.objects where bucket_id = 'photos'`)).length, 2);
  });

  for (const [name, uid] of [['friend', U.friend], ['stranger', U.stranger], ['signed-out user', null]]) {
    test(`${name} reads 0 owner objects`, async () => {
      assert.equal((await visibleRows(db, uid, `select name from storage.objects where bucket_id = 'photos'`)).length, 0);
    });
  }

  test('owner cannot update (rename) an object', async () => {
    const r = await tryWrite(db, U.owner, `update storage.objects set name = $1 where name = $2`,
      [`${U.owner}/renamed.jpg`, mine.params[3]]);
    assert.ok(r.denied || r.rowCount === 0);
  });

  test('stranger cannot delete owner object; owner can', async () => {
    const r = await tryWrite(db, U.stranger, 'delete from storage.objects where name = $1', [mine.params[3]]);
    assert.ok(r.denied || r.rowCount === 0);
    await as(db, U.owner, async (tx) => {
      const d = await tx.query('delete from storage.objects where name = $1', [mine.params[3]]);
      assert.equal(d.affectedRows, 1);
    });
  });
});
