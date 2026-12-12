// T-047 moderation on the developer PC. Run at the repo root: node tool/moderation/mod.mjs reports
// Key: env JATHRA_MOD_KEY, else tool/moderation/mod.local.json {"key"}. Never printed, never committed.
import { readFileSync } from 'node:fs';

const USAGE = 'usage: mod.mjs reports [--all] | remove <report-id> | dismiss <report-id> | '
  + 'suspend <user-id> "<reason>" | unsuspend <user-id> | purge';

class Fail extends Error {}

function readJson(path) {
  try {
    return JSON.parse(readFileSync(new URL(path, import.meta.url), 'utf8'));
  } catch {
    return {}; // a parse error message can quote the file, and the file holds the key
  }
}

const uuid = (s) => {
  if (!/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(s ?? '')) throw new Fail(USAGE);
  return s;
};

async function main([cmd, arg, reason]) {
  // Check the arguments before any request.
  if (!['reports', 'remove', 'dismiss', 'suspend', 'unsuspend', 'purge'].includes(cmd)) throw new Fail(USAGE);
  if (['remove', 'dismiss', 'suspend', 'unsuspend'].includes(cmd)) uuid(arg);
  if (cmd === 'suspend' && !reason?.trim()) throw new Fail(USAGE);

  const key = process.env.JATHRA_MOD_KEY || readJson('./mod.local.json').key;
  if (!key) throw new Fail('No key: set JATHRA_MOD_KEY or tool/moderation/mod.local.json {"key": "..."}');
  const url = process.env.SUPABASE_URL || readJson('../../env.local.json').SUPABASE_URL;
  if (!url) throw new Fail('No URL: set SUPABASE_URL or env.local.json');

  // New secret keys go in apikey only. A legacy JWT key also needs Authorization.
  const headers = { apikey: key, 'content-type': 'application/json' };
  if (key.startsWith('eyJ')) headers.authorization = `Bearer ${key}`;

  const rpc = async (name, body = {}) => {
    const res = await fetch(new URL(`/rest/v1/rpc/${name}`, url), {
      method: 'POST', headers, body: JSON.stringify(body), signal: AbortSignal.timeout(30000),
    });
    const text = await res.text();
    if (!res.ok) throw new Fail(`${name} failed: HTTP ${res.status} ${text.replaceAll(key, '***')}`);
    return text ? JSON.parse(text) : null;
  };

  if (cmd === 'reports') {
    const list = await rpc('mod_list_reports', { include_closed: arg === '--all' });
    // JSON.stringify escapes control characters: user text cannot drive the terminal.
    for (const r of list) console.log(JSON.stringify(r));
    console.log(`${list.length} report(s)`);
    return;
  }
  if (cmd === 'remove') {
    const r = (await rpc('mod_list_reports', { include_closed: true })).find((x) => x.id === arg.toLowerCase());
    if (!r) throw new Fail('No report with that id');
    if (r.item_type === 'photo') {
      // Files first: the rpc refuses to delete the row while they exist. Deleting a missing file is not an error.
      const base = `${uuid(r.reported_user_id)}/${uuid(r.item_id)}`;
      const res = await fetch(new URL('/storage/v1/object/photos', url), {
        method: 'DELETE', headers, body: JSON.stringify({ prefixes: [`${base}.jpg`, `${base}_t.jpg`] }),
        signal: AbortSignal.timeout(30000),
      });
      if (!res.ok) throw new Fail(`storage delete failed: HTTP ${res.status} ${(await res.text()).replaceAll(key, '***')}`);
    }
    await rpc('mod_remove_content', { item_type: r.item_type, item_id: r.item_id });
  }
  if (cmd === 'dismiss') await rpc('mod_set_report', { id: arg, status: 'dismissed' });
  if (cmd === 'suspend') await rpc('mod_suspend', { uid: arg, reason: reason.trim() });
  if (cmd === 'unsuspend') await rpc('mod_unsuspend', { uid: arg });
  if (cmd === 'purge') await rpc('mod_purge');
  console.log('Done.');
}

main(process.argv.slice(2)).catch((e) => {
  console.error(e instanceof Fail ? e.message : `Request failed: ${e.name}`);
  process.exitCode = 1;
});
