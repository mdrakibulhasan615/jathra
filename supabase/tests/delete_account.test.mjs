// T-013 account deletion (written first). Contract (T-013 Plan):
//   supabase/migrations/20261206000100_m1_delete_account.sql
//   public.delete_account() returns void: security definer, set search_path = ''.
//   Raises (P0001) while storage.objects in bucket 'photos' with folder = auth.uid() exist.
//   Else deletes auth.users where id = auth.uid() (cascade: profiles, place_statuses, photos, entitlements, ...).
//   revoke all from public, anon; grant execute to authenticated.
import { test, before, describe } from 'node:test';
import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import { makeDb, U, as, tryWrite, insertPlace, isDenied } from './_harness.mjs';

const CALL = 'select public.delete_account()';

async function addPhoto(db, uid, place = 'place:MYS') {
  const id = randomUUID();
  const path = `${uid}/${id}.jpg`;
  await db.query(`insert into public.photos (id, user_id, place_id, path, thumb_path, bytes, thumb_bytes, width, height, visibility)
    values ($1, $2, $3, $4, $5, 1000, 100, 10, 10, 'private')`, [id, uid, place, path, `${uid}/${id}_t.jpg`]);
  return path;
}

// Rows per table for uid, counted as superuser inside the client transaction.
async function counts(tx, uid) {
  await tx.exec('reset role');
  const one = async (sql) => Number((await tx.query(sql, [uid])).rows[0].n);
  const out = {
    users: await one('select count(*) n from auth.users where id = $1'),
    profiles: await one('select count(*) n from public.profiles where id = $1'),
    places: await one('select count(*) n from public.place_statuses where user_id = $1'),
    photos: await one('select count(*) n from public.photos where user_id = $1'),
    entitlements: await one('select count(*) n from public.entitlements where user_id = $1'),
  };
  return out;
}

async function seed(db, uid) {
  await insertPlace(db, uid, 'MYS');
  await insertPlace(db, uid, 'JPN');
  await addPhoto(db, uid);
  await db.query(`insert into public.entitlements (user_id, plan, expires_at) values ($1, 'premium', now() + interval '1 day')`, [uid]);
}

describe('public.delete_account()', () => {
  let db;
  before(async () => {
    db = await makeDb();
    await seed(db, U.owner);
    await seed(db, U.stranger);
    await db.query(`insert into storage.buckets (id, name) values ('other', 'other') on conflict do nothing`);
  });

  test('is security definer with an empty search_path', async () => {
    const r = await db.query(`select prosecdef, proconfig from pg_proc where oid = 'public.delete_account()'::regprocedure`);
    assert.equal(r.rows.length, 1, 'function missing');
    assert.equal(r.rows[0].prosecdef, true);
    assert.ok((r.rows[0].proconfig ?? []).some((c) => /^search_path=(""|)$/.test(c)), `proconfig ${r.rows[0].proconfig}`);
  });

  test('owner deletes own auth user and all cascaded rows', async () => {
    await as(db, U.owner, async (tx) => {
      await tx.query(CALL);
      assert.deepEqual(await counts(tx, U.owner), { users: 0, profiles: 0, places: 0, photos: 0, entitlements: 0 });
    });
  });

  test('other users are untouched', async () => {
    await as(db, U.owner, async (tx) => {
      await tx.query(CALL);
      assert.deepEqual(await counts(tx, U.stranger), { users: 1, profiles: 1, places: 2, photos: 1, entitlements: 1 });
      const n = Number((await tx.query('select count(*) n from auth.users')).rows[0].n);
      assert.equal(n, Object.values(U).length - 1, 'exactly one auth user deleted');
    });
  });

  test('signed-out user (anon) cannot execute', async () => {
    const r = await tryWrite(db, null, CALL);
    assert.ok(r.denied, 'anon must get permission denied');
    const left = await db.query('select count(*) n from auth.users');
    assert.equal(Number(left.rows[0].n), Object.values(U).length);
  });

  test('PUBLIC has no execute grant; authenticated has', async () => {
    const r = await db.query(`select has_function_privilege('anon', 'public.delete_account()', 'execute') a,
      has_function_privilege('authenticated', 'public.delete_account()', 'execute') b`);
    assert.equal(r.rows[0].a, false);
    assert.equal(r.rows[0].b, true);
  });

  test('raises while own objects remain in bucket photos; nothing is deleted', async () => {
    await db.transaction(async (tx) => {
      await tx.query(`insert into storage.objects (bucket_id, name, owner) values ('photos', $1, $2)`,
        [`${U.owner}/${randomUUID()}_t.jpg`, U.owner]);
      await tx.exec('set local role authenticated');
      await tx.query(`select set_config('request.jwt.claim.sub', $1, true)`, [U.owner]);
      await tx.exec('savepoint s');
      await assert.rejects(tx.query(CALL), (e) => {
        assert.ok(!isDenied(e), `must be a raise, not a permission error: ${e?.message}`);
        assert.equal(e?.code, 'P0001', `code ${e?.code} ${e?.message}`);
        return true;
      });
      await tx.exec('rollback to savepoint s');
      assert.deepEqual(await counts(tx, U.owner), { users: 1, profiles: 1, places: 2, photos: 1, entitlements: 1 });
      await tx.rollback();
    });
  });

  test('objects of other users or other buckets do not block', async () => {
    await db.transaction(async (tx) => {
      await tx.query(`insert into storage.objects (bucket_id, name, owner) values ('photos', $1, $2), ('other', $3, $4)`,
        [`${U.stranger}/${randomUUID()}.jpg`, U.stranger, `${U.owner}/x.jpg`, U.owner]);
      await tx.exec('set local role authenticated');
      await tx.query(`select set_config('request.jwt.claim.sub', $1, true)`, [U.owner]);
      await tx.query(CALL);
      assert.equal((await counts(tx, U.owner)).users, 0);
      await tx.rollback();
    });
  });
});
