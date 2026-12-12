---
id: T-047
title: Block, report, moderation (SAFE-02)
status: DONE   # BACKLOG|PLANNING|DESIGNING|BUILDING|TESTING|REVIEWING|DEV_CHECKIN|DONE|BLOCKED
milestone: POST_MVP  # MVP|POST_MVP
complexity: high  # normal|high (high = Reviewer runs)
tdd: true
ui: true
review: true
designer_codes: false
external: []
depends_on: [T-046]
completed: 2026-12-12
fix_loops: 1
---
✅ DONE 2026-12-12

# T-047 Block, report, moderation (SAFE-02)

## Goal
M3 (PLAN_OVERVIEW §6 + "M3 spec"). Block/unblock, report a user, developer moderation script, support contact, legal docs.

## Acceptance criteria
- [x] Block cuts access both ways and hides requests
- [x] Report stored (insert-only, rate limit); reporter stops seeing the reported item
- [x] Script on developer PC: list reports, remove content, suspend user; suspended user shares nothing; no privileged key in app
- [x] Support email shown in app (one constant; ES14 todo -> clear placeholder, set before release)
- [x] PRIVACY.md + TERMS.md cover climbs, wishlist, peak reports, friends, reports, age 13
- [x] Export and account delete include new records
- [x] Access tests: blocked (both ways), suspended

## Plan (Planner if high, else CEO)
Files: NEW migration `supabase/migrations/20261215000100_m3_block_report.sql` (additive only), `lib/app/support.dart` (`const supportEmail = 'support@set-before-release.invalid'; // ES14`), `tool/moderation/mod.mjs` + `mod.test.mjs` (Node fetch, no deps), `supabase/tests/block_report_access.test.mjs`, `test/app/friends_safety_test.dart`. CHANGE `lib/social/{friends_remote,supabase_friends_remote}.dart`, `lib/app/friends/friends_tab.dart`, `lib/app/settings/settings_tab*.dart`, `lib/app/account/export.dart` (param `social` -> key 'social'), `test/app/friends_fakes.dart`, `supabase/tests/{no_privileged_key,schema}.test.mjs` (TABLES += reports; walk tool/, skip *.local.*; check-ignore mod.local.json), docs/legal/{PRIVACY,TERMS}.md.

SQL: every function security definer, `set search_path=''`, explicit `revoke all from public, anon, authenticated` then grant (default privileges grant all new public functions; auth_stub.sql:27).
- `public.reports`: id uuid pk; reporter_id null -> auth.users on delete set null; item_type check in ('user') (T-050 adds 'photo'); item_id text; reported_user_id uuid not null NO FK; reported_username (copy); reason check spam|harassment|inappropriate|other; note <=500; status open|actioned|dismissed; created_at. Unique partial (reporter_id,item_type,item_id) where status='open'. RLS on, no policy, revoke all from clients.
- `private.suspensions` (user_id pk no FK, username, reason, created_at, lifted_at). `private.is_suspended(uid)` = row with lifted_at null.
- Redefine `private.can_view_profile(viewer,owner)`: false if either suspended (plus block). THE helper for every friend-visible read in T-048..T-052.
- Redefine `private.friend_ready` (+ not suspended; suspended target -> user_not_found), `public.list_friends` (+ hide suspended). Trigger `friendships_guard` before insert/update: 'account_suspended'.
- authenticated only: `block_user(other)` (not_signed_in, cannot_block_self; insert blocks on conflict nothing; delete friendship rows both ways; unblock never restores), `unblock_user(other)` (own row only), `list_blocked()` (user_id, username, created_at; own), `report_user(target, reason, note null)` (not_signed_in; self; no profile -> user_not_found; open duplicate -> no-op; advisory lock + 10/24h -> 'report_limit_daily' (peak_reports pattern); insert with username copy; block target), `export_social()` jsonb {username, friends[{username,state}], blocks[{username,created_at}], reports_made[{item_type,reported_username,reason,note,created_at}], suspended|null}; never reports about the caller.
- service_role only: `mod_list_reports(include_closed=false)` (+ open_count_for_user), `mod_set_report(id,status)`, `mod_remove_content(item_type,item_id)` ('user' -> profiles.username=null, reports -> actioned; check username guard allows it), `mod_suspend(uid,reason)`, `mod_unsuspend(uid)`, `mod_purge()` (closed reports + lifted suspensions older than 12 months).
- Account delete: delete_account unchanged. Blocks cascade; reporter's reports keep reporter_id null; reports about / suspension of deleted user stay (no FK, username copy, max 12 months; state in PRIVACY.md).

Dart: `enum ReportReason{spam,harassment,inappropriate,other}`; `BlockedUser(userId, username?)`; FriendRequestError += suspended (account_suspended), reportLimit; cannot_block_self -> self. FriendsRemote += block, unblock, blocked(), report(id, reason, {note}), exportSocial(). Settings export adds social when signed in; failure fails export (as photos).
Script (run at repo root): `node tool/moderation/mod.mjs reports [--all] | remove <report-id> | dismiss <report-id> | suspend <uuid> "<reason>" | unsuspend <uuid> | purge`. Key env JATHRA_MOD_KEY, else tool/moderation/mod.local.json {"key"}; URL env SUPABASE_URL else env.local.json. POST /rest/v1/rpc/mod_*; never print key; validate uuids; missing key -> exit 1. Check sb_secret_ header rules with Context7.
UI: see Design. Acceptance tests: block both ways, suspended (viewer and owner), direct table access denied, 11th report, duplicate, mod_* denied to clients, export own data only, account-delete trail; widget tests; script tests (key order, missing key, key not printed, bad uuid).
## Design (Designer)
Existing tokens/motion only (TextStyles, Palette, Gap, Ph).
1. More button: Press + SizedBox.square(Gap.tap) + Icon(Ph.dotsThree, ink2); key `friend-more-<id>`, semantics "More options for @x". Friend/outgoing after Remove/Cancel; incoming beside name. Ignored while _busy; spinner in place while blocking ("Blocking @x").
2. showGlassSheet("@x"): ListRow(Ph.lock "Block @x", "You will not see each other.") + ListRow(Ph.flag "Report @x", "Report and block this user."); pop choice, then dialog.
3. Block dialog "Block @x?" / "You will not see each other or send requests. You are no longer friends. Unblock does not restore the friendship." Cancel (autofocus), destructive "Block" (Ph.lock). Via _act.
4. Report dialog: add `Widget? content` to GlassDialog; showGlassDialog padding += viewInsetsOf (keyboard). Title "Report @x", body "This user is also blocked.", RadioGroup<ReportReason> "Spam"/"Harassment"/"Inappropriate content"/"Other"; AppTextField "Note (optional)" 2-4 lines, limit 500, helper "Up to 500 characters"; ErrorLine. Cancel (autofocus), destructive "Report and block" (Ph.flag, disabled until reason).
5. Busy: button loading, inputs + Cancel off, PopScope(canPop:!busy). Error keeps dialog + input: reportLimit "You sent many reports today. Try again tomorrow."; notFound "No user has that username."; offline/unknown = AuthErrorText. Success: close, reload.
6. _Success live line: "Blocked @x." / "Report sent. @x is blocked." / "Unblocked @x."
7. Last section _Title "Blocked (n)", hidden if 0; name or "User without a username" + AppButton.text "Unblock" (semantics "Unblock @x" / "Unblock user without a username"; no confirm; _rowError). blocked() loads in _reload, same try.
8. "Your account is suspended. Contact $supportEmail." on send (status line) and accept (row error). _act catches `suspended` BEFORE its swallow-and-reload; _send must not treat it as stale profile.
9. Settings About card after Licences (Divider): key `support-row`, Ph.info, "Contact support" + SelectableText(supportEmail, bodySm); min 56, no tap, no url_launcher.
Test 360 dp at 200% text (dialog inset affects all dialogs).
## Build notes (Builder)
files: NEW supabase/migrations/20261215000100_m3_block_report.sql (not pushed), tool/moderation/mod.mjs, lib/app/support.dart; CHANGE lib/social/{friends_remote,supabase_friends_remote}.dart, lib/app/friends/friends_tab.dart, lib/app/account/export.dart, lib/app/settings/{settings_tab,settings_tab_view}.dart, lib/design/components/glass_dialog.dart, docs/legal/*, test/app/friends_fakes.dart.
results: analyze clean; flutter 817 pass/81 skip; DB 252/252; mod 6/6.
deviations: fake blocked() no longer logs calls; mod_purge also deletes >12-month records of deleted accounts; friendships_guard -> request_not_found if other side suspended/blocked; block_user takes send pair lock; script Authorization only for legacy eyJ keys.
open: push migration before shipping this app build (friend list fails without it); ES14 placeholder; sb_secret_ key never tried live.
## Test report (Tester)
PASS. analyze clean; flutter 817/81 skip; DB 252/252 (+2 added after); mod 6/6; debug APK ok. 7/7 criteria (ES14 placeholder). No weakened tests.
notes: suspended caller still reads own friend list, can block/report; after `mod remove` user can re-set same username; key scan skips *.local.* under lib/ too.
not tested: device; live Supabase + sb_secret_ key; settings_tab passing exportSocial (read only).
## Review verdict (Reviewer)
NEEDS_FIXES. SQL safe for live push; no code blocker.
loop 1 blocking: no T-047 screenshots -> test/app/t047_shots_test.dart (Tester).
CEO also applies (cheap, pre-push): removed username -> private.blocked_words exact; report note limit counts code points like DB (Builder).
accepted: suspended user may block/report. Ops: `mod.mjs purge` monthly.
loop 1 result: PASS (re-review). Fixes in; large-text row squeeze also fixed (>1.3x buttons drop below name).
final gate: analyze clean; flutter 818 pass/99 skip; DB 254/254; mod 6/6.
live push: first DENIED by auto-mode check; developer approved -> pushed, remote up to date (ES17 done).

## Developer sign-off
- [x] Approved on: auto, developer 2026-12-12 (M3 AUTONOMY)
