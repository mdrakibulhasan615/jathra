// Test harness for T-008 access rules. Not a test file (no *.test.mjs name).
import { PGlite } from '@electric-sql/pglite';
import { readFileSync, readdirSync, existsSync } from 'node:fs';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
// MIGRATIONS_DIR: test-only override (harness self-check against a scratch schema).
export const migrationsDir = process.env.MIGRATIONS_DIR ?? join(here, '..', 'migrations');

export const U = {
  owner: '00000000-0000-4000-8000-000000000001',
  friend: '00000000-0000-4000-8000-000000000002',
  linkViewer: '00000000-0000-4000-8000-000000000003',
  stranger: '00000000-0000-4000-8000-000000000004',
  blocked: '00000000-0000-4000-8000-000000000005',
  blocker: '00000000-0000-4000-8000-000000000006',
};

export function migrationFiles() {
  if (!existsSync(migrationsDir)) throw new Error(`no migrations folder: ${migrationsDir}`);
  const files = readdirSync(migrationsDir).filter((f) => f.endsWith('.sql')).sort();
  if (files.length === 0) throw new Error(`no migration files in ${migrationsDir}`);
  return files.map((f) => join(migrationsDir, f));
}

// Fresh DB: auth stub, then every migration in name order, then one auth.users row per test user.
export async function makeDb({ users = Object.values(U) } = {}) {
  const db = new PGlite();
  await db.exec(readFileSync(join(here, 'auth_stub.sql'), 'utf8'));
  for (const f of migrationFiles()) await db.exec(readFileSync(f, 'utf8'));
  for (const id of users) {
    await db.query('insert into auth.users (id, email) values ($1, $2)', [id, `${id.slice(-2)}@test.invalid`]);
  }
  return db;
}

// Run fn as a client role. uid null = signed out (anon). Always rolls back.
export async function as(db, uid, fn) {
  let out;
  try {
    await db.transaction(async (tx) => {
      await tx.exec(`set local role ${uid ? 'authenticated' : 'anon'}`);
      await tx.query(`select set_config('request.jwt.claim.sub', $1, true)`, [uid ?? '']);
      out = await fn(tx);
      throw ROLLBACK;
    });
  } catch (e) {
    if (e !== ROLLBACK) throw e;
  }
  return out;
}
const ROLLBACK = Symbol('rollback');

// Same as `as`, but keeps the writes (commit).
export async function asCommit(db, uid, fn) {
  return db.transaction(async (tx) => {
    await tx.exec(`set local role ${uid ? 'authenticated' : 'anon'}`);
    await tx.query(`select set_config('request.jwt.claim.sub', $1, true)`, [uid ?? '']);
    return fn(tx);
  });
}

// Rows a client role can read. A permission error counts as 0 rows (both mean "no access").
export async function visibleRows(db, uid, sql, params = []) {
  return as(db, uid, async (tx) => {
    try {
      return (await tx.query(sql, params)).rows;
    } catch (e) {
      if (isDenied(e)) return [];
      throw e;
    }
  });
}

export function isDenied(e) {
  return e?.code === '42501' || /permission denied|row-level security/i.test(e?.message ?? '');
}

// Try a client write. Returns { denied, rowCount }. A write is "blocked" if it throws a
// permission/RLS error or touches 0 rows. Callers also check the table as superuser.
export async function tryWrite(db, uid, sql, params = []) {
  return as(db, uid, async (tx) => {
    try {
      const r = await tx.query(sql, params);
      return { denied: false, rowCount: r.affectedRows ?? 0 };
    } catch (e) {
      if (isDenied(e)) return { denied: true, rowCount: 0 };
      throw e;
    }
  });
}

export async function insertPlace(db, userId, country, extra = {}) {
  const row = { status: 'been', updated_at: new Date().toISOString(), ...extra };
  await db.query(
    `insert into public.place_statuses (user_id, id, country_id, status, updated_at)
     values ($1, $2, $3, $4, $5)`,
    [userId, `place:${country}`, country, row.status, row.updated_at],
  );
}
