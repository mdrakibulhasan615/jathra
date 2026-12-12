// T-047 block, report, moderation (written first). Contract: ticket T-047 Plan,
// supabase/migrations/20261215000100_m3_block_report.sql (additive only).
import { test, before, beforeEach, describe } from 'node:test';
import assert from 'node:assert/strict';
import { makeDb, migrationFiles, U, as, asCommit, visibleRows, tryWrite, isDenied } from './_harness.mjs';

const EXTRA = Array.from({ length: 11 }, (_, i) => `00000000-0000-4000-8000-0000000001${String(i).padStart(2, '0')}`);
const NAMES = { owner: 'olga', friend: 'fred', linkViewer: 'lina', stranger: 'sam', blocked: 'bea', blocker: 'bob' };
const CLIENT = ['block_user(uuid)', 'unblock_user(uuid)', 'list_blocked()', 'report_user(uuid,text,text)', 'export_social()'];
const MOD = ['mod_list_reports(boolean)', 'mod_set_report(uuid,text)', 'mod_remove_content(text,text)',
  'mod_suspend(uuid,text)', 'mod_unsuspend(uuid)', 'mod_purge()'];

let db;
before(async () => {
  db = await makeDb({ users: [...Object.values(U), ...EXTRA] });
  const set = 'update public.profiles set age_confirmed_at = now(), username = $2 where id = $1';
  for (const [k, n] of Object.entries(NAMES)) await db.query(set, [U[k], n]);
  for (const [i, id] of EXTRA.entries()) await db.query(set, [id, `user_${i}`]);
});
beforeEach(async () => {
  await db.exec('delete from public.friendships; delete from public.blocks; delete from private.friend_request_log');
  // Missing before the migration.
  await db.exec('delete from public.reports; delete from private.suspensions').catch(() => {});
  await db.query('update public.profiles set username = $2 where id = $1', [U.friend, NAMES.friend]);
});

const call = (uid, sql, params = []) => asCommit(db, uid, async (tx) => (await tx.query(sql, params)).rows);
const send = async (uid, name) => (await call(uid, 'select public.send_friend_request($1) r', [name]))[0].r;
const accept = (uid, requester) => call(uid, 'select public.accept_friend_request($1)', [requester]);
const befriend = async () => { await send(U.owner, NAMES.friend); await accept(U.friend, U.owner); };
const block = (uid, other) => call(uid, 'select public.block_user($1)', [other]);
const unblock = (uid, other) => call(uid, 'select public.unblock_user($1)', [other]);
const blockedList = async (uid) =>
  (await call(uid, 'select user_id, username from public.list_blocked()')).map((r) => `${r.username}:${r.user_id}`);
const report = (uid, target, reason = 'spam', note = null) =>
  call(uid, 'select public.report_user($1, $2, $3)', [target, reason, note]);
const exportSocial = async (uid) => (await call(uid, 'select public.export_social() j'))[0].j;
const list = async (uid) => (await call(uid, 'select username, state from public.list_friends()'))
  .map((r) => `${r.username}:${r.state}`).sort();
const mod = (sql, params = []) => db.transaction(async (tx) => {
  await tx.exec('set local role service_role');
  return (await tx.query(sql, params)).rows;
});
const suspend = (uid, reason = 'abuse') => mod('select public.mod_suspend($1, $2)', [uid, reason]);
const unsuspend = (uid) => mod('select public.mod_unsuspend($1)', [uid]);
const rows = async (sql, params = []) => (await db.query(sql, params)).rows;
const reports = () => rows('select * from public.reports order by created_at');
const ships = () => rows('select * from public.friendships');
const canView = async (v, o) => (await rows('select private.can_view_profile($1, $2) r', [v, o]))[0].r;
const raises = (p, msg) => assert.rejects(p, (e) => {
  assert.equal(e.code, 'P0001', `${e.code} ${e.message}`);
  if (msg) assert.equal(e.message, msg);
  return true;
});

test('migration file _m3_block_report.sql exists', () => {
  const names = migrationFiles().map((f) => f.split(/[\\/]/).pop());
  assert.ok(names.includes('20261215000100_m3_block_report.sql'), names.join(','));
});

describe('grants and direct access', () => {
  const info = async (sig) => (await rows(`select p.prosecdef, p.proconfig,
    has_function_privilege('anon', p.oid, 'execute') anon,
    has_function_privilege('authenticated', p.oid, 'execute') auth,
    has_function_privilege('service_role', p.oid, 'execute') svc
    from pg_proc p where p.oid = $1::regprocedure`, [`public.${sig}`]))[0];

  test('client rpcs: definer, empty search_path, authenticated only', async () => {
    for (const sig of CLIENT) {
      const f = await info(sig);
      assert.deepEqual([f.prosecdef, f.proconfig, f.anon, f.auth], [true, ['search_path=""'], false, true], sig);
    }
  });

  test('mod_* rpcs: service_role only', async () => {
    for (const sig of MOD) {
      const f = await info(sig);
      assert.deepEqual([f.prosecdef, f.proconfig, f.anon, f.auth, f.svc],
        [true, ['search_path=""'], false, false, true], sig);
    }
    for (const uid of [U.owner, null]) {
      for (const sql of ['select * from public.mod_list_reports()', `select public.mod_suspend('${U.friend}', 'x')`,
        'select public.mod_purge()']) {
        await assert.rejects(as(db, uid, (tx) => tx.query(sql)), (e) => isDenied(e), `${uid} ${sql}`);
      }
    }
  });

  test('argument names (the app and the script call by name)', async () => {
    const names = async (sig, n) => (await rows('select proargnames a from pg_proc where oid = $1::regprocedure',
      [`public.${sig}`]))[0].a.slice(0, n);
    assert.deepEqual(await names('block_user(uuid)', 1), ['other']);
    assert.deepEqual(await names('unblock_user(uuid)', 1), ['other']);
    assert.deepEqual(await names('report_user(uuid,text,text)', 3), ['target', 'reason', 'note']);
    assert.deepEqual(await names('mod_list_reports(boolean)', 1), ['include_closed']);
    assert.deepEqual(await names('mod_set_report(uuid,text)', 2), ['id', 'status']);
    assert.deepEqual(await names('mod_remove_content(text,text)', 2), ['item_type', 'item_id']);
    assert.deepEqual(await names('mod_suspend(uuid,text)', 2), ['uid', 'reason']);
    assert.deepEqual(await names('mod_unsuspend(uuid)', 1), ['uid']);
  });

  test('reports and suspensions: no client read or write', async () => {
    await report(U.owner, U.friend);
    await suspend(U.stranger);
    for (const uid of [U.owner, U.friend, U.stranger, null]) {
      for (const t of ['public.reports', 'private.suspensions']) {
        assert.equal((await visibleRows(db, uid, `select * from ${t}`)).length, 0, `${uid} read ${t}`);
        assert.ok((await tryWrite(db, uid, `delete from ${t}`)).denied, `${uid} delete ${t}`);
      }
      assert.ok((await tryWrite(db, uid, `insert into public.reports (item_type, item_id, reported_user_id, reason)
        values ('user', 'x', $1, 'spam')`, [U.friend])).denied, `${uid} insert`);
      assert.ok((await tryWrite(db, uid, "update public.reports set status = 'dismissed'")).denied, `${uid} update`);
    }
  });

  test('signed-out calls are denied', async () => {
    for (const sql of [`select public.block_user('${U.friend}')`, `select public.unblock_user('${U.friend}')`,
      'select * from public.list_blocked()', `select public.report_user('${U.friend}', 'spam')`,
      'select public.export_social()']) {
      await assert.rejects(as(db, null, (tx) => tx.query(sql)), (e) => isDenied(e), sql);
    }
  });
});

describe('block', () => {
  for (const [name, by, other] of [['requester blocks', U.owner, U.friend], ['addressee blocks', U.friend, U.owner]]) {
    test(`${name}: access cut both ways, friendship gone, no new request either way`, async () => {
      await befriend();
      await block(by, other);
      await block(by, other); // twice is fine
      assert.equal(await canView(U.owner, U.friend), false);
      assert.equal(await canView(U.friend, U.owner), false);
      assert.deepEqual(await ships(), []);
      await raises(send(U.owner, NAMES.friend), 'user_not_found');
      await raises(send(U.friend, NAMES.owner), 'user_not_found');
    });
  }

  test('pending requests are removed and hidden', async () => {
    await send(U.friend, NAMES.owner);
    await block(U.owner, U.friend);
    assert.deepEqual(await list(U.owner), []);
    assert.deepEqual(await list(U.friend), []);
    await raises(accept(U.owner, U.friend), 'request_not_found');
  });

  test('list_blocked is own only; unblock removes own row only and restores nothing', async () => {
    await befriend();
    await block(U.owner, U.friend);
    assert.deepEqual(await blockedList(U.owner), [`${NAMES.friend}:${U.friend}`]);
    assert.deepEqual(await blockedList(U.friend), []);
    await unblock(U.friend, U.owner); // the blocked user cannot lift it
    assert.equal((await blockedList(U.owner)).length, 1);
    await unblock(U.owner, U.friend);
    assert.deepEqual(await blockedList(U.owner), []);
    assert.deepEqual(await ships(), []);
    assert.equal(await canView(U.owner, U.friend), false);
    assert.equal(await send(U.owner, NAMES.friend), 'outgoing');
  });

  test('self', async () => {
    await raises(block(U.owner, U.owner), 'cannot_block_self');
  });
});

describe('report', () => {
  test('stored with username copy; reporter is blocked from the item', async () => {
    await befriend();
    await report(U.owner, U.friend, 'harassment', 'rude');
    const [r, ...more] = await reports();
    assert.equal(more.length, 0);
    assert.deepEqual(
      [r.reporter_id, r.item_type, r.item_id, r.reported_user_id, r.reported_username, r.reason, r.note, r.status],
      [U.owner, 'user', U.friend, U.friend, NAMES.friend, 'harassment', 'rude', 'open']);
    assert.equal(await canView(U.owner, U.friend), false);
    assert.equal(await canView(U.friend, U.owner), false);
    assert.deepEqual(await ships(), []);
    assert.equal((await blockedList(U.owner)).length, 1);
  });

  test('open duplicate is a no-op; after dismiss a new one is stored', async () => {
    await report(U.owner, U.friend);
    await report(U.owner, U.friend, 'other');
    const [first, ...more] = await reports();
    assert.equal(more.length, 0);
    await mod('select public.mod_set_report($1, $2)', [first.id, 'dismissed']);
    await report(U.owner, U.friend);
    assert.equal((await reports()).length, 2);
  });

  test('limit: 10 in 24 h, the 11th fails; old rows expire', async () => {
    for (let i = 0; i < 10; i++) await report(U.owner, EXTRA[i]);
    await raises(report(U.owner, EXTRA[10]), 'report_limit_daily');
    assert.equal((await reports()).length, 10);
    await report(U.stranger, EXTRA[10]); // per caller
    await db.query("update public.reports set created_at = now() - interval '25 hours' where reporter_id = $1", [U.owner]);
    await report(U.owner, EXTRA[10]);
  });

  test('bad input: self, unknown user, bad reason, note over 500', async () => {
    await raises(report(U.owner, U.owner));
    await raises(report(U.owner, '00000000-0000-4000-8000-00000000ffff'), 'user_not_found');
    await assert.rejects(report(U.owner, U.friend, 'rude'));
    await assert.rejects(report(U.owner, U.friend, 'spam', 'x'.repeat(501)));
    assert.deepEqual(await reports(), []);
    await report(U.owner, U.friend, 'spam', 'x'.repeat(500));
    assert.equal((await reports()).length, 1);
  });
});

describe('suspended', () => {
  for (const [role, who] of [['viewer', U.friend], ['owner', U.owner]]) {
    test(`suspended ${role}: no shared reads either way; unsuspend restores`, async () => {
      await befriend();
      await suspend(who);
      assert.equal(await canView(U.friend, U.owner), false);
      assert.equal(await canView(U.owner, U.friend), false);
      const other = who === U.owner ? U.friend : U.owner;
      assert.deepEqual(await list(other), []);
      await unsuspend(who);
      assert.equal(await canView(U.friend, U.owner), true);
      assert.deepEqual(await list(other), [`${who === U.owner ? NAMES.owner : NAMES.friend}:friend`]);
    });
  }

  test('suspended user cannot send or accept; others get user_not_found', async () => {
    await send(U.stranger, NAMES.owner);
    await suspend(U.owner);
    await raises(send(U.owner, NAMES.friend), 'account_suspended');
    await raises(accept(U.owner, U.stranger), 'account_suspended');
    await raises(send(U.friend, NAMES.owner), 'user_not_found');
    assert.equal((await ships()).length, 1);
    assert.equal((await ships())[0].status, 'pending');
  });
});

describe('moderation', () => {
  test('pending request from a user who is suspended later cannot be accepted', async () => {
    await send(U.friend, NAMES.owner);
    await suspend(U.friend);
    await raises(accept(U.owner, U.friend), 'request_not_found');
    await raises(send(U.owner, NAMES.friend), 'user_not_found');
    assert.equal((await ships())[0].status, 'pending');
  });

  test('purge: open records of a deleted account go after 12 months, not before', async () => {
    const id = '00000000-0000-4000-8000-000000000197';
    await db.query('insert into auth.users (id) values ($1)', [id]);
    await db.query("update public.profiles set age_confirmed_at = now(), username = 'temp_c' where id = $1", [id]);
    await report(U.owner, id);
    await suspend(id);
    await db.query('delete from auth.users where id = $1', [id]);
    const counts = async () => [(await reports()).length, (await rows('select 1 from private.suspensions')).length];
    await mod('select public.mod_purge()');
    assert.deepEqual(await counts(), [1, 1]);
    await db.exec(`update public.reports set created_at = now() - interval '13 months';
      update private.suspensions set created_at = now() - interval '13 months'`);
    await mod('select public.mod_purge()');
    assert.deepEqual(await counts(), [0, 0]);
  });

  test('list: open by default with open_count_for_user; all includes closed', async () => {
    await report(U.owner, U.friend);
    await report(U.stranger, U.friend);
    await report(U.owner, U.blocked);
    const open = await mod('select * from public.mod_list_reports()');
    assert.equal(open.length, 3);
    const first = open.find((r) => r.reported_user_id === U.friend);
    assert.equal(Number(first.open_count_for_user), 2);
    assert.deepEqual([first.item_type, first.item_id, first.reported_username], ['user', U.friend, NAMES.friend]);
    await mod('select public.mod_set_report($1, $2)', [first.id, 'dismissed']);
    assert.equal((await mod('select * from public.mod_list_reports()')).length, 2);
    assert.equal((await mod('select * from public.mod_list_reports(true)')).length, 3);
  });

  test("remove content 'user': username cleared, reports actioned", async () => {
    await db.query("update public.profiles set username = 'fred_x' where id = $1", [U.friend]);
    await report(U.owner, U.friend);
    await mod('select public.mod_remove_content($1, $2)', ['user', U.friend]);
    assert.equal((await rows('select username from public.profiles where id = $1', [U.friend]))[0].username, null);
    assert.equal((await reports())[0].status, 'actioned');
    const again = () => db.query("update public.profiles set username = 'fred_x' where id = $1", [U.friend]);
    await assert.rejects(again, /username_blocked/);
  });

  test('purge: only closed reports and lifted suspensions older than 12 months', async () => {
    await report(U.owner, U.friend);
    await report(U.owner, U.blocked);
    await report(U.owner, U.stranger);
    await suspend(U.friend);
    await unsuspend(U.friend);
    await suspend(U.blocked);
    await db.query("update public.reports set status = 'dismissed' where reported_user_id <> $1", [U.blocked]);
    const old = "now() - interval '13 months'";
    await db.query(`update public.reports set created_at = ${old} where reported_user_id <> $1`, [U.stranger]);
    await db.exec(`update private.suspensions set created_at = ${old};
      update private.suspensions set lifted_at = ${old} where lifted_at is not null`);
    await mod('select public.mod_purge()');
    assert.deepEqual((await reports()).map((r) => r.reported_user_id).sort(), [U.stranger, U.blocked].sort());
    assert.deepEqual((await rows('select user_id from private.suspensions')).map((r) => r.user_id), [U.blocked]);
  });
});

describe('export and account delete', () => {
  test('export_social: own data only, never reports about the caller', async () => {
    await befriend();
    await send(U.owner, NAMES.linkViewer);
    await block(U.owner, U.blocked);
    await report(U.owner, U.stranger, 'other', 'mine');
    await report(U.friend, U.owner, 'spam', 'secret about owner');
    await befriend().catch(() => {}); // the report blocked the pair
    const j = await exportSocial(U.owner);
    assert.equal(j.username, NAMES.owner);
    assert.equal(j.suspended, null);
    assert.deepEqual(j.blocks.map((b) => b.username).sort(), [NAMES.blocked, NAMES.stranger].sort());
    assert.ok(j.blocks.every((b) => b.created_at));
    assert.deepEqual(j.reports_made.map((r) => [r.item_type, r.reported_username, r.reason, r.note]),
      [['user', NAMES.stranger, 'other', 'mine']]);
    assert.ok(!JSON.stringify(j).includes('secret about owner'));
    assert.deepEqual(j.friends.map((f) => [f.username, f.state]), [[NAMES.linkViewer, 'outgoing']]);
    await suspend(U.owner);
    assert.ok((await exportSocial(U.owner)).suspended);
  });

  test('delete: blocks cascade; reports and suspension stay, reporter id cleared', async () => {
    const [a, b] = ['00000000-0000-4000-8000-000000000198', '00000000-0000-4000-8000-000000000199'];
    for (const [id, n] of [[a, 'temp_a'], [b, 'temp_b']]) {
      await db.query('insert into auth.users (id) values ($1)', [id]);
      await db.query('update public.profiles set age_confirmed_at = now(), username = $2 where id = $1', [id, n]);
    }
    await report(a, b);
    await suspend(b);
    await db.query('delete from auth.users where id = $1', [a]);
    let [r] = await reports();
    assert.deepEqual([r.reporter_id, r.reported_user_id, r.reported_username], [null, b, 'temp_b']);
    assert.deepEqual(await rows('select * from public.blocks'), []);
    await db.query('delete from auth.users where id = $1', [b]);
    [r] = await reports();
    assert.equal(r.reported_username, 'temp_b');
    assert.equal((await rows('select * from private.suspensions where user_id = $1', [b])).length, 1);
  });
});
