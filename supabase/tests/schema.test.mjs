// T-008 schema, guard and control tests.
// Contract the migrations must meet (from the T-008 Plan):
//   public tables: profiles, place_statuses, friendships, blocks, plan_limits, entitlements
//   profiles(id uuid = auth.users.id, profile_visibility text; accepts 'friends' and 'link')
//   friendships(requester_id, addressee_id, status; accepts 'accepted')
//   blocks(blocker_id, blocked_id)
//   plan_limits(plan pk, photos_total, photos_per_place, max_photo_bytes)
//   entitlements(user_id pk, plan default 'free', expires_at, source default 'manual')
//   private.can_view_profile(viewer uuid, owner uuid) returns boolean
import { test, before } from 'node:test';
import assert from 'node:assert/strict';
import { makeDb, migrationFiles, U, insertPlace, visibleRows } from './_harness.mjs';

const TABLES = ['blocks', 'entitlements', 'friendships', 'photos', 'place_statuses', 'plan_limits', 'profiles', 'reports']; // photos: T-012, reports: T-047
let db;
before(async () => { db = await makeDb(); });

test('migration files exist (M1 core, access, plans)', () => {
  const names = migrationFiles().map((f) => f.split(/[\\/]/).pop());
  assert.ok(names.some((n) => n.endsWith('_m1_core.sql')), names.join(','));
  assert.ok(names.some((n) => n.endsWith('_m1_access.sql')), names.join(','));
  assert.ok(names.some((n) => n.endsWith('_m1_plans.sql')), names.join(','));
  assert.ok(names.some((n) => n.endsWith('_m1_photos.sql')), names.join(',')); // T-012
});

test('all M1 tables exist in public', async () => {
  const r = await db.query(`select relname from pg_class c join pg_namespace n on n.oid = c.relnamespace
    where n.nspname = 'public' and c.relkind = 'r' order by relname`);
  const names = r.rows.map((x) => x.relname);
  for (const t of TABLES) assert.ok(names.includes(t), `missing table ${t}`);
});

test('guard: every public table has row level security on', async () => {
  const r = await db.query(`select relname, relrowsecurity from pg_class c join pg_namespace n on n.oid = c.relnamespace
    where n.nspname = 'public' and c.relkind in ('r', 'p')`);
  assert.ok(r.rows.length >= TABLES.length, 'expected the M1 tables');
  const off = r.rows.filter((x) => !x.relrowsecurity).map((x) => x.relname);
  assert.deepEqual(off, [], `RLS off on: ${off.join(', ')}`);
});

test('guard: anon has no table privilege in public', async () => {
  const r = await db.query(`select table_name, privilege_type from information_schema.role_table_grants
    where grantee = 'anon' and table_schema = 'public'`);
  assert.deepEqual(r.rows, []);
});

test('guard: can_view_profile is security definer with empty search_path', async () => {
  const r = await db.query(`select p.prosecdef, p.proconfig from pg_proc p join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'private' and p.proname = 'can_view_profile'`);
  assert.equal(r.rows.length, 1, 'private.can_view_profile missing');
  assert.equal(r.rows[0].prosecdef, true);
  assert.ok((r.rows[0].proconfig ?? []).some((c) => /^search_path=(""|)$/.test(c)), String(r.rows[0].proconfig));
});

test('control: with RLS off, a stranger reads the owner rows (harness proof)', async () => {
  const ctl = await makeDb();
  await insertPlace(ctl, U.owner, 'MYS');
  assert.equal((await visibleRows(ctl, U.stranger, 'select * from public.place_statuses')).length, 0, 'RLS on: 0 rows');
  await ctl.exec('alter table public.place_statuses disable row level security');
  const rows = await visibleRows(ctl, U.stranger, 'select * from public.place_statuses');
  assert.equal(rows.length, 1, 'RLS off: the stranger must see the row, else the harness does not switch roles');
  await ctl.close();
});

test('sign-up trigger makes one profile per auth.users row', async () => {
  const r = await db.query('select id from public.profiles order by id');
  assert.deepEqual(r.rows.map((x) => x.id), Object.values(U).sort());
});

test('check: country_id must be 3 upper-case letters', async () => {
  for (const bad of ['MY', 'mys', 'MYSX', 'M1S']) {
    await assert.rejects(
      db.query(`insert into public.place_statuses (user_id, id, country_id, status, updated_at)
        values ($1, $2, $3, 'been', now())`, [U.owner, `place:${bad}`, bad]),
      /check|violat/i, bad);
  }
});

test('check: id must be place:<country_id>', async () => {
  await assert.rejects(
    db.query(`insert into public.place_statuses (user_id, id, country_id, status, updated_at)
      values ($1, 'place:THA', 'MYS', 'been', now())`, [U.owner]),
    /check|violat/i);
});

test('check: status must be been, lived or wishlist', async () => {
  for (const ok of ['been', 'lived', 'wishlist']) {
    const c = { been: 'BRN', lived: 'SGP', wishlist: 'JPN' }[ok];
    await db.query(`insert into public.place_statuses (user_id, id, country_id, status, updated_at)
      values ($1, $2, $3, $4, now())`, [U.stranger, `place:${c}`, c, ok]);
  }
  await assert.rejects(
    db.query(`insert into public.place_statuses (user_id, id, country_id, status, updated_at)
      values ($1, 'place:KOR', 'KOR', 'visited', now())`, [U.stranger]),
    /check|violat/i);
});

test('check: notes max 20000 characters', async () => {
  await db.query(`insert into public.place_statuses (user_id, id, country_id, status, updated_at, notes)
    values ($1, 'place:IDN', 'IDN', 'been', now(), $2)`, [U.stranger, 'x'.repeat(20000)]);
  await assert.rejects(
    db.query(`insert into public.place_statuses (user_id, id, country_id, status, updated_at, notes)
      values ($1, 'place:PHL', 'PHL', 'been', now(), $2)`, [U.stranger, 'x'.repeat(20001)]),
    /check|violat/i);
});

test('check: primary key is (user_id, id)', async () => {
  await insertPlace(db, U.blocker, 'VNM');
  await insertPlace(db, U.blocked, 'VNM'); // other user, same id: allowed
  await assert.rejects(insertPlace(db, U.blocker, 'VNM'), /duplicate|unique/i);
});

test('plan_limits: beta seed free 20/5/400 KB, premium 100/20', async () => {
  const r = await db.query('select * from public.plan_limits order by plan');
  const by = Object.fromEntries(r.rows.map((x) => [x.plan, x]));
  assert.ok(by.free && by.premium, 'free and premium rows');
  assert.equal(Number(by.free.photos_total), 20);
  assert.equal(Number(by.free.photos_per_place), 5);
  assert.ok([400000, 409600].includes(Number(by.free.max_photo_bytes)), String(by.free.max_photo_bytes));
  assert.equal(Number(by.premium.photos_total), 100);
  assert.equal(Number(by.premium.photos_per_place), 20);
});

test('entitlements: defaults plan free, source manual', async () => {
  await db.query('insert into public.entitlements (user_id) values ($1)', [U.linkViewer]);
  const r = await db.query('select plan, source, expires_at from public.entitlements where user_id = $1', [U.linkViewer]);
  assert.equal(r.rows[0].plan, 'free');
  assert.equal(r.rows[0].source, 'manual');
  assert.equal(r.rows[0].expires_at, null);
});
