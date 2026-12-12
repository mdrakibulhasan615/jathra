// T-034 climbs + peak wishlist (written first). Contract for the Builder:
//   supabase/migrations/20261207000100_m2_climbs.sql
//   public.climbs: user_id uuid not null -> auth.users on delete cascade; id uuid; peak_id text;
//     year int not null; month int null (1..12); day int null (1..31, needs month); route text; partners text;
//     notes text; created_at, updated_at (client clock), deleted_at, server_updated_at (default clock_timestamp()).
//     primary key (user_id, id). Upsert target: on conflict (user_id, id).
//   public.peak_wishlist: user_id uuid not null -> auth.users on delete cascade; peak_id text;
//     created_at, updated_at, deleted_at, server_updated_at. primary key (user_id, peak_id).
//   CHECKs (both tables): peak_id ~ '^peak:Q[0-9]+$'. climbs: year 1900..(current year + 1);
//     char_length(notes) <= 2000 (code points; the app counts UTF-16 units <= 2000, always stricter);
//     char_length(route) <= 200; char_length(partners) <= 300 (same consts in DriftPeaksRepository).
//   Sync trigger like place_statuses: newer updated_at wins, equal/older dropped, server_updated_at set.
//   RLS owner-only (select/insert/update/delete, authenticated); anon: no grants.
//   delete_account(): climbs + wishlist go too (FK cascade from auth.users).
import { test, before, describe } from 'node:test';
import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import { makeDb, migrationFiles, U, as, asCommit, visibleRows, tryWrite, isDenied } from './_harness.mjs';

const NOW_Y = new Date().getUTCFullYear();
// A rule rejected the row: CHECK (23514), NOT NULL (23502) or a trigger raise (P0001). Not a missing table or RLS.
const isCheck = (e) => !!e && !isDenied(e) && ['23514', '23502', 'P0001'].includes(e.code);

async function insClimb(db, uid, extra = {}) {
  const r = { id: randomUUID(), peak_id: 'peak:Q513', year: 2020, month: null, day: null, route: null, partners: null,
    notes: null, updated_at: '2026-01-01T00:00:00Z', ...extra };
  await db.query(`insert into public.climbs (user_id, id, peak_id, year, month, day, route, partners, notes, updated_at)
    values ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10)`,
  [uid, r.id, r.peak_id, r.year, r.month, r.day, r.route, r.partners, r.notes, r.updated_at]);
  return r.id;
}
const insWish = (db, uid, peak = 'peak:Q513') =>
  db.query(`insert into public.peak_wishlist (user_id, peak_id, updated_at) values ($1, $2, now())`, [uid, peak]);

test('migration file _m2_climbs.sql exists', () => {
  const names = migrationFiles().map((f) => f.split(/[\\/]/).pop());
  assert.ok(names.some((n) => n.endsWith('_m2_climbs.sql')), names.join(','));
});

describe('access', () => {
  let db, ownerClimb;
  before(async () => {
    db = await makeDb();
    ownerClimb = await insClimb(db, U.owner);
    await insClimb(db, U.owner, { peak_id: 'peak:Q60967' });
    await insWish(db, U.owner);
    await insClimb(db, U.stranger);
    await insWish(db, U.stranger, 'peak:Q1');
  });

  test('owner reads only own climbs and wishlist', async () => {
    assert.equal((await visibleRows(db, U.owner, 'select * from public.climbs')).length, 2);
    assert.equal((await visibleRows(db, U.owner, 'select * from public.peak_wishlist')).length, 1);
  });

  for (const [name, uid] of [['friend', U.friend], ['stranger', U.stranger], ['signed-out user', null]]) {
    test(`${name} reads 0 owner climbs and wishlist rows`, async () => {
      assert.equal((await visibleRows(db, uid, 'select * from public.climbs where user_id = $1', [U.owner])).length, 0);
      assert.equal((await visibleRows(db, uid, 'select * from public.peak_wishlist where user_id = $1', [U.owner])).length, 0);
    });

    test(`${name} cannot update or delete owner climbs and wishlist`, async () => {
      for (const sql of [
        `update public.climbs set notes = 'x', updated_at = now() + interval '1 minute' where user_id = $1`,
        'delete from public.climbs where user_id = $1',
        `update public.peak_wishlist set deleted_at = now(), updated_at = now() + interval '1 minute' where user_id = $1`,
        'delete from public.peak_wishlist where user_id = $1',
      ]) {
        const r = await tryWrite(db, uid, sql, [U.owner]);
        assert.ok(r.denied || r.rowCount === 0, `blocked: ${sql}`);
      }
      const c = await db.query('select notes from public.climbs where user_id = $1', [U.owner]);
      assert.deepEqual(c.rows.map((x) => x.notes), [null, null]);
      const w = await db.query('select deleted_at from public.peak_wishlist where user_id = $1', [U.owner]);
      assert.deepEqual(w.rows.map((x) => x.deleted_at), [null]);
    });
  }

  test('owner inserts, upserts, soft-deletes and deletes own rows', async () => {
    await as(db, U.owner, async (tx) => {
      const id = randomUUID();
      await tx.query(`insert into public.climbs (user_id, id, peak_id, year, updated_at)
        values ($1, $2, 'peak:Q42', 2019, '2026-01-01T00:00:00Z')`, [U.owner, id]);
      await tx.query(`insert into public.climbs (user_id, id, peak_id, year, notes, updated_at, deleted_at)
        values ($1, $2, 'peak:Q42', 2019, 'gone', '2026-01-02T00:00:00Z', '2026-01-02T00:00:00Z')
        on conflict (user_id, id) do update set notes = excluded.notes, updated_at = excluded.updated_at,
        deleted_at = excluded.deleted_at`, [U.owner, id]);
      const r = await tx.query('select notes, deleted_at from public.climbs where id = $1', [id]);
      assert.equal(r.rows[0].notes, 'gone');
      assert.ok(r.rows[0].deleted_at, 'soft delete kept');
      await tx.query(`insert into public.peak_wishlist (user_id, peak_id, updated_at) values ($1, 'peak:Q42', now())
        on conflict (user_id, peak_id) do update set updated_at = excluded.updated_at`, [U.owner]);
      assert.equal((await tx.query('delete from public.climbs where id = $1', [id])).affectedRows, 1);
      assert.equal((await tx.query(`delete from public.peak_wishlist where peak_id = 'peak:Q42'`)).affectedRows, 1);
    });
  });

  test('owner cannot write rows for another user_id', async () => {
    const a = await tryWrite(db, U.owner, `insert into public.climbs (user_id, id, peak_id, year, updated_at)
      values ($1, $2, 'peak:Q42', 2019, now())`, [U.stranger, randomUUID()]);
    assert.ok(a.denied);
    const b = await tryWrite(db, U.owner, `insert into public.peak_wishlist (user_id, peak_id, updated_at)
      values ($1, 'peak:Q42', now())`, [U.stranger]);
    assert.ok(b.denied);
    const c = await tryWrite(db, U.owner, `update public.climbs set user_id = $1, updated_at = now() + interval '1 minute'
      where id = $2`, [U.stranger, ownerClimb]);
    assert.ok(c.denied || c.rowCount === 0);
    const still = await db.query('select user_id from public.climbs where id = $1', [ownerClimb]);
    assert.equal(still.rows[0].user_id, U.owner);
  });

  test('signed-out user cannot insert', async () => {
    assert.ok((await tryWrite(db, null, `insert into public.climbs (user_id, id, peak_id, year, updated_at)
      values ($1, $2, 'peak:Q42', 2019, now())`, [U.owner, randomUUID()])).denied);
    assert.ok((await tryWrite(db, null, `insert into public.peak_wishlist (user_id, peak_id, updated_at)
      values ($1, 'peak:Q42', now())`, [U.owner])).denied);
  });

  test('anon has no table privileges', async () => {
    const r = await db.query(`select has_table_privilege('anon', 'public.climbs', 'select') a,
      has_table_privilege('anon', 'public.peak_wishlist', 'select') b`);
    assert.deepEqual(r.rows[0], { a: false, b: false });
  });
});

describe('checks', () => {
  let db;
  before(async () => { db = await makeDb({ users: [U.owner] }); });

  // Runs the insert as the owner; returns null on success, else the error.
  const tryClimb = (extra) => as(db, U.owner, async (tx) => {
    try {
      await tx.query(`insert into public.climbs (user_id, id, peak_id, year, month, day, route, partners, notes, updated_at)
        values ($1, $2, $3, $4, $5, $6, $7, $8, $9, now())`,
      [U.owner, randomUUID(), extra.peak_id ?? 'peak:Q513', extra.year ?? 2020, extra.month ?? null, extra.day ?? null,
        extra.route ?? null, extra.partners ?? null, extra.notes ?? null]);
      return null;
    } catch (e) { return e; }
  });
  const ok = async (extra) => assert.equal(await tryClimb(extra), null, `should accept ${JSON.stringify(extra).slice(0, 80)}`);
  const bad = async (extra) => {
    const e = await tryClimb(extra);
    assert.ok(e, `should reject ${JSON.stringify(extra).slice(0, 80)}`);
    assert.ok(isCheck(e), `must be a check, not ${e.code}: ${e.message}`);
  };

  test('peak_id form peak:Q<digits>', async () => {
    await ok({ peak_id: 'peak:Q60967' });
    for (const p of ['Q60967', 'peak:60967', 'peak:Q', 'peak:q1', 'peak:Q1x', 'place:MYS', ' peak:Q1']) await bad({ peak_id: p });
  });

  test('wishlist peak_id form', async () => {
    const e = await as(db, U.owner, async (tx) => {
      try {
        await tx.query(`insert into public.peak_wishlist (user_id, peak_id, updated_at) values ($1, 'peak:abc', now())`, [U.owner]);
        return null;
      } catch (err) { return err; }
    });
    assert.ok(isCheck(e), `bad wishlist peak_id rejected by a check: ${e?.code} ${e?.message}`);
  });

  test('year 1900..current+1, not null', async () => {
    await ok({ year: 1900 });
    await ok({ year: NOW_Y });
    await ok({ year: NOW_Y + 1 });
    await bad({ year: 1899 });
    await bad({ year: NOW_Y + 2 });
    const e = await as(db, U.owner, async (tx) => {
      try {
        await tx.query(`insert into public.climbs (user_id, id, peak_id, updated_at) values ($1, $2, 'peak:Q1', now())`,
          [U.owner, randomUUID()]);
        return null;
      } catch (err) { return err; }
    });
    assert.ok(isCheck(e), `null year rejected: ${e?.code} ${e?.message}`);
  });

  test('month 1..12, day 1..31 and needs a month', async () => {
    await ok({ month: 3, day: 31 });
    await bad({ month: 0 });
    await bad({ month: 13 });
    await bad({ month: 3, day: 32 });
    await bad({ day: 5 });
  });

  test('notes <= 2000 code points (2000 emoji = 4000 UTF-16 units still accepted)', async () => {
    await ok({ notes: 'a'.repeat(2000) });
    await ok({ notes: '\u{1F3D4}'.repeat(2000) });
    await bad({ notes: 'a'.repeat(2001) });
  });

  test('route <= 200, partners <= 300', async () => {
    await ok({ route: 'r'.repeat(200), partners: 'p'.repeat(300) });
    await bad({ route: 'r'.repeat(201) });
    await bad({ partners: 'p'.repeat(301) });
  });
});

describe('sync trigger', () => {
  let db;
  before(async () => { db = await makeDb({ users: [U.owner] }); });
  const upsert = (id, notes, at) => asCommit(db, U.owner, (tx) => tx.query(
    `insert into public.climbs (user_id, id, peak_id, year, notes, updated_at) values ($1, $2, 'peak:Q1', 2020, $3, $4)
     on conflict (user_id, id) do update set notes = excluded.notes, updated_at = excluded.updated_at`,
    [U.owner, id, notes, at]));
  const wish = (at, del) => asCommit(db, U.owner, (tx) => tx.query(
    `insert into public.peak_wishlist (user_id, peak_id, updated_at, deleted_at) values ($1, 'peak:Q1', $2, $3)
     on conflict (user_id, peak_id) do update set updated_at = excluded.updated_at, deleted_at = excluded.deleted_at`,
    [U.owner, at, del]));

  test('climbs: newer wins, older/equal dropped, server_updated_at set', async () => {
    const id = randomUUID();
    await upsert(id, 'a', '2026-02-01T00:00:00Z');
    const s1 = (await db.query('select server_updated_at from public.climbs where id = $1', [id])).rows[0].server_updated_at;
    assert.ok(s1);
    await upsert(id, 'old', '2026-01-01T00:00:00Z');
    await upsert(id, 'same', '2026-02-01T00:00:00Z');
    assert.equal((await db.query('select notes from public.climbs where id = $1', [id])).rows[0].notes, 'a');
    await upsert(id, 'new', '2026-03-01T00:00:00Z');
    const r = (await db.query('select notes, server_updated_at from public.climbs where id = $1', [id])).rows[0];
    assert.equal(r.notes, 'new');
    assert.ok(r.server_updated_at > s1);
  });

  test('wishlist: older tombstone does not undo a newer add', async () => {
    await wish('2026-02-01T00:00:00Z', null);
    await wish('2026-01-01T00:00:00Z', '2026-01-01T00:00:00Z');
    let r = (await db.query(`select deleted_at, server_updated_at from public.peak_wishlist where peak_id = 'peak:Q1'`)).rows[0];
    assert.equal(r.deleted_at, null);
    assert.ok(r.server_updated_at);
    await wish('2026-03-01T00:00:00Z', '2026-03-01T00:00:00Z');
    r = (await db.query(`select deleted_at from public.peak_wishlist where peak_id = 'peak:Q1'`)).rows[0];
    assert.ok(r.deleted_at);
  });
});

describe('delete_account()', () => {
  test('removes own climbs and wishlist; other users keep theirs', async () => {
    const db = await makeDb();
    await insClimb(db, U.owner);
    await insWish(db, U.owner);
    await insClimb(db, U.stranger);
    await insWish(db, U.stranger);
    await as(db, U.owner, async (tx) => {
      await tx.query('select public.delete_account()');
      await tx.exec('reset role');
      const n = async (t, uid) => Number((await tx.query(`select count(*) n from public.${t} where user_id = $1`, [uid])).rows[0].n);
      assert.deepEqual([await n('climbs', U.owner), await n('peak_wishlist', U.owner)], [0, 0]);
      assert.deepEqual([await n('climbs', U.stranger), await n('peak_wishlist', U.stranger)], [1, 1]);
    });
  });
});
