// Seeds friendships and blocks as superuser (no client writes in M1).
import { U } from './_harness.mjs';

// friend: accepted friend. blocked: accepted friend whom the owner blocked.
// blocker: accepted friend who blocked the owner. linkViewer, stranger: no relation.
export async function seedRelations(db, ownerVisibility) {
  await db.query(`insert into public.friendships (requester_id, addressee_id, status) values
    ($1, $2, 'accepted'), ($3, $1, 'accepted'), ($1, $4, 'accepted')`, [U.owner, U.friend, U.blocked, U.blocker]);
  await db.query(`insert into public.blocks (blocker_id, blocked_id) values ($1, $2), ($3, $1)`,
    [U.owner, U.blocked, U.blocker]);
  await setVisibility(db, ownerVisibility);
}

export async function setVisibility(db, v) {
  await db.query('update public.profiles set profile_visibility = $1 where id = $2', [v, U.owner]);
}
