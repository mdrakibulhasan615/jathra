// T-038 peak reports (written first). Contract for the Builder:
//   supabase/migrations/20261209000100_m2_peak_reports.sql
//   public.peak_reports: id uuid pk default gen_random_uuid(); user_id uuid not null default auth.uid() -> auth.users
//     on delete cascade; type text check in ('missing','error'); peak_id text null (not null when type = 'error');
//     name text, country text, height_m int, note text check char_length(note) <= 500; created_at default now().
//   RLS: insert own rows (authenticated) only. NO select/update/delete policy; anon: no grants.
//   Trigger before insert: user already has >= 10 rows in last 24h -> raise exception 'report_limit_daily' (P0001).
import { test, before, describe } from 'node:test';
import assert from 'node:assert/strict';
import { makeDb, migrationFiles, U, as, visibleRows, tryWrite, isDenied } from './_harness.mjs';

const isCheck = (e) => !!e && !isDenied(e) && ['23514', '23502', 'P0001'].includes(e.code);
const SQL = `insert into public.peak_reports (user_id, type, peak_id, name, country, height_m, note)
  values ($1, $2, $3, $4, $5, $6, $7)`;
const row = (uid, o = {}) => [uid, o.type ?? 'missing', o.peak_id ?? null, o.name ?? 'Mt Foo', o.country ?? null, o.height_m ?? null, o.note ?? null];

// Runs one insert as uid in a rolled-back tx; returns null on success, else the error.
const tryIns = (db, uid, o) => as(db, uid, async (tx) => {
  try { await tx.query(SQL, row(uid ?? U.owner, o)); return null; } catch (e) { return e; }
});

test('migration file _m2_peak_reports.sql exists', () => {
  const names = migrationFiles().map((f) => f.split(/[\\/]/).pop());
  assert.ok(names.some((n) => n.endsWith('_m2_peak_reports.sql')), names.join(','));
});

describe('access', () => {
  let db;
  before(async () => { db = await makeDb(); });

  test('owner inserts own missing and error reports', async () => {
    assert.equal(await tryIns(db, U.owner, {}), null);
    assert.equal(await tryIns(db, U.owner, { type: 'error', peak_id: 'peak:Q513', name: 'Everest', height_m: 8849, note: 'x' }), null);
  });

  test('nobody reads reports, not even the owner', async () => {
    await as(db, U.owner, (tx) => tx.query(SQL, row(U.owner)));
    await db.query(SQL, row(U.owner)); // superuser row so the table is not empty
    for (const uid of [U.owner, U.stranger, null]) {
      assert.equal((await visibleRows(db, uid, 'select * from public.peak_reports')).length, 0, String(uid));
    }
    assert.equal((await db.query('select count(*)::int n from public.peak_reports')).rows[0].n >= 1, true);
  });

  test('stranger cannot update or delete owner reports', async () => {
    for (const sql of [`update public.peak_reports set name = 'x'`, 'delete from public.peak_reports']) {
      for (const uid of [U.stranger, U.owner]) {
        const r = await tryWrite(db, uid, sql);
        assert.ok(r.denied || r.rowCount === 0, `${uid}: ${sql}`);
      }
    }
    assert.equal((await db.query(`select count(*)::int n from public.peak_reports where name = 'x'`)).rows[0].n, 0);
  });

  test('signed-out user cannot insert', async () => {
    assert.ok((await tryWrite(db, null, SQL, row(U.owner))).denied);
  });

  test('owner cannot insert for another user_id', async () => {
    assert.ok((await tryWrite(db, U.owner, SQL, row(U.stranger))).denied);
  });

  test('anon has no table privileges', async () => {
    const r = await db.query(`select has_table_privilege('anon', 'public.peak_reports', 'insert') i,
      has_table_privilege('anon', 'public.peak_reports', 'select') s`);
    assert.deepEqual(r.rows[0], { i: false, s: false });
  });

  test('no location column', async () => {
    const r = await db.query(`select column_name from information_schema.columns where table_name = 'peak_reports'`);
    assert.ok(r.rows.length > 0);
    assert.ok(!r.rows.some((c) => /lat|lon|loc|geo/i.test(c.column_name)), r.rows.map((c) => c.column_name).join(','));
  });
});

describe('checks', () => {
  let db;
  before(async () => { db = await makeDb({ users: [U.owner] }); });

  test('note <= 500 (code points)', async () => {
    assert.equal(await tryIns(db, U.owner, { note: 'a'.repeat(500) }), null);
    assert.equal(await tryIns(db, U.owner, { note: '\u{1F3D4}'.repeat(500) }), null);
    const e = await tryIns(db, U.owner, { note: 'a'.repeat(501) });
    assert.ok(isCheck(e), `${e?.code} ${e?.message}`);
  });

  test('type error needs peak_id; missing may omit it', async () => {
    const e = await tryIns(db, U.owner, { type: 'error', peak_id: null });
    assert.ok(isCheck(e), `${e?.code} ${e?.message}`);
    assert.equal(await tryIns(db, U.owner, { type: 'missing', peak_id: null }), null);
  });

  test('type only missing|error', async () => {
    const e = await tryIns(db, U.owner, { type: 'other' });
    assert.ok(isCheck(e), `${e?.code} ${e?.message}`);
  });
});

describe('daily limit trigger', () => {
  test('10 reports allowed, 11th denied with report_limit_daily; other user unaffected', async () => {
    const db = await makeDb();
    const ins = (uid) => db.transaction(async (tx) => {
      await tx.exec('set local role authenticated');
      await tx.query(`select set_config('request.jwt.claim.sub', $1, true)`, [uid]);
      await tx.query(SQL, row(uid));
    });
    for (let i = 0; i < 10; i++) await ins(U.owner);
    await assert.rejects(ins(U.owner), (e) => e.code === 'P0001' && /report_limit_daily/.test(e.message));
    await ins(U.stranger);
  });

  test('spoofed old created_at does not dodge the limit', async () => {
    const db = await makeDb();
    const ins = () => db.transaction(async (tx) => {
      await tx.exec('set local role authenticated');
      await tx.query(`select set_config('request.jwt.claim.sub', $1, true)`, [U.owner]);
      await tx.query(`insert into public.peak_reports (user_id, type, name, created_at) values ($1, 'missing', 'x', now() - interval '30 days')`, [U.owner]);
    });
    for (let i = 0; i < 10; i++) await ins();
    await assert.rejects(ins(), (e) => e.code === 'P0001' && /report_limit_daily/.test(e.message));
  });

  test('reports older than 24h do not count', async () => {
    const db = await makeDb({ users: [U.owner] });
    await db.exec('alter table public.peak_reports disable trigger peak_reports_limit'); // trigger stamps now(); seed old rows raw
    for (let i = 0; i < 10; i++) {
      await db.query(`insert into public.peak_reports (user_id, type, name, created_at) values ($1, 'missing', 'old', now() - interval '25 hours')`, [U.owner]);
    }
    await db.exec('alter table public.peak_reports enable trigger peak_reports_limit');
    assert.equal(await tryIns(db, U.owner, {}), null);
  });
});
