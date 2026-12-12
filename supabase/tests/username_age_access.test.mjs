// T-045 age check and username (written first). Contract for the Builder:
//   supabase/migrations/20261213000100_m3_username_age.sql (additive only)
//   public.profiles.age_confirmed_at timestamptz (no client update grant)
//   public.confirm_age(): security definer, sets now() on the caller's profile; signed-in only
//   private.blocked_words(word text, exact bool): no client access
//   before insert/update trigger on profiles.username: P0001 'age_not_confirmed' / 'username_blocked'
import { test, before, describe } from 'node:test';
import assert from 'node:assert/strict';
import { makeDb, migrationFiles, U, as, asCommit, visibleRows, tryWrite, isDenied } from './_harness.mjs';

const SET = 'update public.profiles set username = $2 where id = $1';
const RPC = 'select public.confirm_age()';

// Error of one username write as uid (rolled back); null on success.
const trySet = (db, uid, name, target = uid) => as(db, uid, async (tx) => {
  try { await tx.query(SET, [target, name]); return null; } catch (e) { return e; }
});
const confirm = (db, uid) => asCommit(db, uid, (tx) => tx.query(RPC));
const row = async (db, id) =>
  (await db.query('select username, age_confirmed_at from public.profiles where id = $1', [id])).rows[0];
const isRaise = (e, msg) => e?.code === 'P0001' && e.message.includes(msg);
const show = (e) => `${e?.code} ${e?.message}`;

test('migration file _m3_username_age.sql exists', () => {
  const names = migrationFiles().map((f) => f.split(/[\\/]/).pop());
  assert.ok(names.includes('20261213000100_m3_username_age.sql'), names.join(','));
});

describe('age check', () => {
  let db;
  before(async () => { db = await makeDb(); });

  test('new profile has no age_confirmed_at', async () => {
    assert.equal((await row(db, U.owner)).age_confirmed_at, null);
  });

  test('username refused before confirm_age (age_not_confirmed)', async () => {
    const e = await trySet(db, U.owner, 'anna_1');
    assert.ok(isRaise(e, 'age_not_confirmed'), show(e));
  });

  test('other profile fields still update without the age check', async () => {
    const r = await tryWrite(db, U.owner, `update public.profiles set home_country = 'MYS' where id = $1`, [U.owner]);
    assert.deepEqual(r, { denied: false, rowCount: 1 });
  });

  test('client cannot write age_confirmed_at: owner, stranger, signed-out', async () => {
    for (const uid of [U.owner, U.stranger, null]) {
      const r = await tryWrite(db, uid, 'update public.profiles set age_confirmed_at = now() where id = $1', [U.owner]);
      assert.ok(r.denied || (uid !== U.owner && r.rowCount === 0), `${uid}: ${JSON.stringify(r)}`);
    }
    assert.equal((await row(db, U.owner)).age_confirmed_at, null);
  });

  test('signed-out user cannot call confirm_age', async () => {
    await assert.rejects(as(db, null, (tx) => tx.query(RPC)), (e) => isDenied(e));
    const r = await db.query(`select has_function_privilege('anon', 'public.confirm_age()', 'execute') x`);
    assert.equal(r.rows[0].x, false);
  });

  test('confirm_age marks only the caller; owner reads it, stranger does not', async () => {
    await confirm(db, U.owner);
    assert.notEqual((await row(db, U.owner)).age_confirmed_at, null);
    assert.equal((await row(db, U.stranger)).age_confirmed_at, null);
    const sel = 'select age_confirmed_at from public.profiles where id = $1';
    assert.equal((await visibleRows(db, U.owner, sel, [U.owner])).length, 1);
    for (const uid of [U.stranger, null]) {
      assert.equal((await visibleRows(db, uid, sel, [U.owner])).length, 0, String(uid));
    }
  });

  test('confirm_age twice does not fail', async () => {
    await confirm(db, U.owner);
    await confirm(db, U.owner);
  });
});

describe('username', () => {
  let db;
  before(async () => {
    db = await makeDb();
    await confirm(db, U.owner);
    await confirm(db, U.stranger);
  });

  test('owner sets own username (3 and 30 chars)', async () => {
    for (const n of ['abc', 'a'.repeat(30), 'anna_1']) {
      const e = await trySet(db, U.owner, n);
      assert.equal(e, null, `${n}: ${show(e)}`);
    }
  });

  test('regex ^[a-z0-9_]{3,30}$', async () => {
    for (const n of ['', 'ab', 'a'.repeat(31), 'Anna', 'an na', 'an-na', 'ánna', 'anna\n']) {
      const e = await trySet(db, U.owner, n);
      assert.equal(e?.code, '23514', `${JSON.stringify(n)}: ${show(e)}`);
    }
  });

  test('unique', async () => {
    await asCommit(db, U.owner, (tx) => tx.query(SET, [U.owner, 'taken_name']));
    const e = await trySet(db, U.stranger, 'taken_name');
    assert.equal(e?.code, '23505', show(e));
  });

  test('stranger and signed-out cannot change the owner username', async () => {
    const before = (await row(db, U.owner)).username;
    for (const uid of [U.stranger, null]) {
      const r = await tryWrite(db, uid, SET, [U.owner, 'hijacked']);
      assert.ok(r.denied || r.rowCount === 0, String(uid));
    }
    assert.equal((await row(db, U.owner)).username, before);
  });

  test('reserved names are refused (exact only)', async () => {
    for (const n of ['admin', 'support', 'jathra', 'moderator']) {
      const e = await trySet(db, U.owner, n);
      assert.ok(isRaise(e, 'username_blocked'), `${n}: ${show(e)}`);
    }
    for (const n of ['jathra_fan', 'supporter1']) {
      const e = await trySet(db, U.owner, n);
      assert.equal(e, null, `${n}: ${show(e)}`);
    }
  });

  test('profanity is refused as a substring, ignoring _', async () => {
    for (const n of ['fuck', 'xx_fuck_99', 'f_u_c_k', 'myfuckname']) {
      const e = await trySet(db, U.owner, n);
      assert.ok(isRaise(e, 'username_blocked'), `${n}: ${show(e)}`);
    }
  });

  test('words inside real names are exact only', async () => {
    for (const n of ['shit', 'rapist']) {
      const e = await trySet(db, U.owner, n);
      assert.ok(isRaise(e, 'username_blocked'), `${n}: ${show(e)}`);
    }
    for (const n of ['harshit', 'therapist']) {
      const e = await trySet(db, U.owner, n);
      assert.equal(e, null, `${n}: ${show(e)}`);
    }
  });

  test('every seeded substring word is refused inside a longer name', async () => {
    const { rows } = await db.query('select word from private.blocked_words where not exact');
    assert.ok(rows.length > 0, 'seed is empty');
    for (const { word } of rows) {
      const n = `x_${word.replaceAll('_', '')}_x`.slice(0, 30);
      const e = await trySet(db, U.owner, n);
      assert.ok(isRaise(e, 'username_blocked'), `${n}: ${show(e)}`);
    }
  });

  test('the trigger also guards a server insert with a username', async () => {
    const id = '00000000-0000-4000-8000-000000000099';
    await db.query('insert into auth.users (id) values ($1)', [id]);
    await db.query('delete from public.profiles where id = $1', [id]);
    await assert.rejects(
      db.query(`insert into public.profiles (id, username) values ($1, 'admin')`, [id]),
      (e) => e.code === 'P0001', // age_not_confirmed or username_blocked
    );
  });
});

describe('private.blocked_words', () => {
  let db;
  before(async () => { db = await makeDb(); });

  test('table exists with seed rows', async () => {
    const r = await db.query('select count(*)::int n from private.blocked_words');
    assert.ok(r.rows[0].n >= 4);
  });

  test('owner, stranger and signed-out cannot read or write it', async () => {
    for (const uid of [U.owner, U.stranger, null]) {
      await assert.rejects(as(db, uid, (tx) => tx.query('select * from private.blocked_words')), (e) => isDenied(e), String(uid));
      for (const sql of [`insert into private.blocked_words (word, exact) values ('zzz', true)`, 'delete from private.blocked_words']) {
        assert.ok((await tryWrite(db, uid, sql)).denied, `${uid}: ${sql}`);
      }
    }
  });
});
