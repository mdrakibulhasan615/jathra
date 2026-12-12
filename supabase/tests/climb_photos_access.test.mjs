// T-037 climb photos (written first). Contract for the Builder:
//   supabase/migrations/20261208000100_m2_climb_photos.sql (NOT pushed)
//   photos.place_id check: ^(place:[A-Z]{3}|peak:Q[0-9]+)$ ; photos.climb_id uuid null, link to the owner's climb,
//   deleting the climb keeps the photo row (climb_id -> null). Limit trigger counts per place_id (so per peak).
//   RLS unchanged: owner-only.
import { test, before, describe } from 'node:test';
import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import { makeDb, migrationFiles, U, as, visibleRows } from './_harness.mjs';

const PEAK = 'peak:Q513';
const INS = `insert into public.photos (id, user_id, place_id, path, thumb_path, bytes, thumb_bytes, width, height, visibility, climb_id)
  values ($1, $2, $3, $4, $5, 1000, 100, 10, 10, 'private', $6)`;
const photo = (uid, place = PEAK, climb = null, id = randomUUID()) =>
  ({ id, params: [id, uid, place, `${uid}/${id}.jpg`, `${uid}/${id}_t.jpg`, climb] });
const addRow = (tx, p) => tx.query(INS, p.params);
const addClimb = async (db, uid, peak = PEAK) => {
  const id = randomUUID();
  await db.query(`insert into public.climbs (user_id, id, peak_id, year, updated_at) values ($1, $2, $3, 2020, now())`, [uid, id, peak]);
  return id;
};

test('migration file _m2_climb_photos.sql exists', () => {
  const names = migrationFiles().map((f) => f.split(/[\/]/).pop());
  assert.ok(names.some((n) => n.endsWith('_m2_climb_photos.sql')), names.join(','));
});

describe('place_id and climb_id', () => {
  let db, climb;
  before(async () => {
    db = await makeDb();
    climb = await addClimb(db, U.owner);
  });

  test('accepts peak:Q123 and keeps place:ISO3', async () => {
    await as(db, U.owner, async (tx) => {
      await addRow(tx, photo(U.owner, 'peak:Q123'));
      await addRow(tx, photo(U.owner, 'place:MYS'));
    });
  });

  for (const bad of ['peak:Q', 'peak:q1', 'peak:Q1x', 'peak:123', 'Q123', ' peak:Q1', 'peak:Q1 ', 'place:mys', 'peak:Q1\nx']) {
    test(`rejects place_id ${JSON.stringify(bad)}`, async () => {
      await assert.rejects(as(db, U.owner, (tx) => addRow(tx, photo(U.owner, bad))), (e) => e?.code === '23514', 'check violation');
    });
  }

  test('climb_id is nullable and may point at an own climb', async () => {
    await as(db, U.owner, async (tx) => {
      const a = photo(U.owner, PEAK, null), b = photo(U.owner, PEAK, climb);
      await addRow(tx, a);
      await addRow(tx, b);
      const r = await tx.query('select id, climb_id from public.photos where id in ($1, $2)', [a.id, b.id]);
      assert.equal(r.rows.find((x) => x.id === a.id).climb_id, null);
      assert.equal(r.rows.find((x) => x.id === b.id).climb_id, climb);
    });
  });

  test('unknown climb_id is rejected', async () => {
    await assert.rejects(as(db, U.owner, (tx) => addRow(tx, photo(U.owner, PEAK, randomUUID()))), (e) => e?.code === '23503');
  });

  test('another user climb_id is rejected', async () => {
    const theirs = await addClimb(db, U.stranger);
    await assert.rejects(as(db, U.owner, (tx) => addRow(tx, photo(U.owner, PEAK, theirs))), (e) => e?.code === '23503');
  });

  test('deleting the climb keeps the photo row, climb_id becomes null', async () => {
    const c = await addClimb(db, U.owner);
    const p = photo(U.owner, PEAK, c);
    await addRow(db, p);
    await db.query('delete from public.climbs where id = $1', [c]);
    const r = await db.query('select climb_id, user_id from public.photos where id = $1', [p.id]);
    assert.equal(r.rows.length, 1, 'photo row survives');
    assert.equal(r.rows[0].climb_id, null);
    assert.equal(r.rows[0].user_id, U.owner, 'owner kept (set null must not null user_id)');
  });
});

describe('per-peak limit', () => {
  let db;
  before(async () => {
    db = await makeDb();
    await db.query(`update public.plan_limits set photos_total = 10, photos_per_place = 2 where plan = 'free'`);
  });

  test('photos of different climbs of one peak all count', async () => {
    const c1 = await addClimb(db, U.owner), c2 = await addClimb(db, U.owner);
    await assert.rejects(as(db, U.owner, async (tx) => {
      await addRow(tx, photo(U.owner, PEAK, c1));
      await addRow(tx, photo(U.owner, PEAK, c2));
      await addRow(tx, photo(U.owner, PEAK, c1));
    }), (e) => e?.code === 'P0001' && /photo_limit_place/.test(e.message) && /\b2\b/.test(String(e.hint)));
  });

  test('a photo with no climb counts too', async () => {
    const c1 = await addClimb(db, U.owner);
    await assert.rejects(as(db, U.owner, async (tx) => {
      await addRow(tx, photo(U.owner, PEAK, null));
      await addRow(tx, photo(U.owner, PEAK, c1));
      await addRow(tx, photo(U.owner, PEAK, null));
    }), (e) => e?.code === 'P0001' && /photo_limit_place/.test(e.message));
  });

  test('other peaks and other users do not share the count', async () => {
    await as(db, U.owner, async (tx) => {
      await addRow(tx, photo(U.owner, PEAK));
      await addRow(tx, photo(U.owner, PEAK));
      await addRow(tx, photo(U.owner, 'peak:Q42'));
      await tx.exec('reset role');
      await addRow(tx, photo(U.stranger, PEAK));
    });
  });
});

describe('owner-only access', () => {
  let db, mine;
  before(async () => {
    db = await makeDb();
    const c = await addClimb(db, U.owner);
    mine = photo(U.owner, PEAK, c);
    await addRow(db, mine);
  });

  for (const [name, uid] of [['friend', U.friend], ['stranger', U.stranger], ['signed-out user', null]]) {
    test(`${name} reads 0 peak photos`, async () => {
      assert.equal((await visibleRows(db, uid, 'select * from public.photos')).length, 0);
    });
  }

  test('owner reads own peak photo with climb_id', async () => {
    const rows = await visibleRows(db, U.owner, 'select climb_id from public.photos');
    assert.equal(rows.length, 1);
    assert.ok(rows[0].climb_id);
  });

  test('stranger cannot insert a peak photo for the owner', async () => {
    await assert.rejects(as(db, U.stranger, (tx) => addRow(tx, photo(U.owner, PEAK))), (e) => ['42501', '23514'].includes(e?.code));
  });

  test('owner cannot re-point a photo (no update policy)', async () => {
    const r = await as(db, U.owner, (tx) => tx.query('update public.photos set climb_id = null where id = $1', [mine.id])
      .then((x) => x.affectedRows, (e) => e.code));
    assert.ok(r === 0 || r === '42501', `got ${r}`);
    const still = await db.query('select climb_id from public.photos where id = $1', [mine.id]);
    assert.ok(still.rows[0].climb_id);
  });
});
