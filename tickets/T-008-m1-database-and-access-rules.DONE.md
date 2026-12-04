---
id: T-008
title: m1-database-and-access-rules
status: DONE
milestone: MVP
complexity: high
tdd: true
ui: false
designer_codes: false
depends_on: [T-007]
completed: 2026-12-04
fix_loops: 0
---

✅ DONE 2026-12-04

# T-008 m1-database-and-access-rules

## Goal
Supabase schema from PLAN section 10 for M1 records. Row-level and storage rules (NFR-02). Plan limits in config (ENT-01, D8, D10). Tests for owner, friend, link viewer, stranger, blocked and signed-out users.
Spec: PLAN_OVERVIEW.md. Context: PROJECT_CONTEXT.md.

## Acceptance criteria
- [x] Schema is in migration files.
- [x] Access tests pass for all six viewer types.
- [x] No privileged key in the app (NFR-03).

## Plan (Planner)
Planner (2026-12-04):
- Migrations: `supabase/migrations/20261204000100_m1_core.sql` (`profiles`, `place_statuses`, sync trigger, `auth.users` insert trigger that makes the profile); `..._0200_m1_access.sql` (inert `friendships`, `blocks`, `private.can_view_profile(viewer, owner)` security definer `search_path=''`, all RLS); `..._0300_m1_plans.sql` (`plan_limits`, `entitlements`). Defer `area_marks` (no live UI writes); storage policies go to T-012.
- `place_statuses`: PK (user_id, id); `id = 'place:'||country_id`; `country_id ~ '^[A-Z]{3}$'`; status in (been, lived, wishlist); year, visit_count, notes (max 20000), created_at, updated_at (client), deleted_at, `server_updated_at` (trigger).
- Sync trigger (BEFORE INSERT/UPDATE): clamp `updated_at` > now()+10 min; return NULL when NEW.updated_at <= OLD.updated_at (older write dropped); `server_updated_at = clock_timestamp()`.
- RLS on every public table; revoke all from anon. place_statuses owner only (SAFE-01). profiles: owner select/update; others select if `can_view_profile` (accepted friend, or link viewer with `profile_visibility='link'`; never if blocked either way). friendships, blocks, entitlements: no client write in M1, owner selects own rows. plan_limits: authenticated select.
- Plan limits (D8, D10, ENT-01): `plan_limits(plan pk, photos_total, photos_per_place, max_photo_bytes)`; beta seed free 20/5/400 KB, premium 100/20. `entitlements(user_id pk, plan default 'free', expires_at, source 'manual')`; developer switches plans by SQL. T-012 enforces photo limits.
- Tests (free, no Docker): PGlite under `supabase/tests/` with its own package.json (no root package.json: it changes check.mjs). `auth_stub.sql` (test only): roles anon/authenticated, `auth.users`, `auth.uid()` from a GUC. Run `node --test supabase/tests`. Cases: owner CRUD; write with another user_id denied; friend, link viewer, stranger, blocked, anon read 0 places; profile access per type; client writes to entitlements/friendships/plan_limits denied; trigger keeps newer, drops older, clamps future; check constraints; guard test every public table has `relrowsecurity`; control test with RLS off (proves the harness).
- Developer steps (after build): `npx supabase login`; `npx supabase link --project-ref <ref>` (DB password); `npx supabase db push`. Or paste the 3 SQL files in order into the dashboard SQL editor. Never a key in the repo. Hosted test users need service_role: not used.
- Risk: PGlite support for `SET ROLE` with RLS (the control test shows it).
## Design (Designer)
## Build notes (Builder)
Tests first (Tester, 2026-12-04): `supabase/tests/` (package.json, auth_stub.sql, _harness.mjs, _relations.mjs, schema, places_access, profiles_access, client_writes, sync_trigger, no_privileged_key `.test.mjs`). 58/59 FAIL only on "no migrations folder"; key scan passes. PGlite 0.3.16: SET ROLE applies RLS (check PASS). Self-check vs a throwaway reference schema: 59/59. Run: `npm --prefix supabase/tests test` (not `node --test supabase/tests`).
Builder (opus, 2026-12-04): `supabase/migrations/20261204000{1,2,3}00_m1_{core,access,plans}.sql`. Trigger functions in schema `private`. Premium `max_photo_bytes` = 409600 (Plan gave none). Added nullable checked `profiles.username`, `profiles.home_country` (PLAN §10). DB tests 59/59. Not yet run on hosted Supabase (developer db push).
- Contract for the Builder (header of schema.test.mjs): `profiles.profile_visibility` in ('friends','link'); `friendships(requester_id, addressee_id, status 'accepted')`; `blocks(blocker_id, blocked_id)`; free `max_photo_bytes` 400000 or 409600.
## Test report (Tester)
## Review verdict (Reviewer)
Review 1 (2026-12-04): PASS. RLS on all 6 tables; owner-only places; can_view_profile blocks both ways, ignores pending, search_path='', revoked from public; functions in `private` (not exposed); anon no grants; no client writes to friendships/blocks/entitlements/plan_limits; profile update limited to 3 columns; trigger correct incl. ON CONFLICT path; sign-up trigger follows Supabase docs. 59/59.
- Non-blocking, fixed by CEO: removed `.catch` in profiles_access.test.mjs:52 (pending insert must succeed); added profile backfill for existing auth users in m1_core.sql. 59/59 after.
- CEO_RECOMMENDATION: T-011 pull uses `server_updated_at > cursor - overlap` (already in the T-011 plan: 2 min).
- After db push: check the Security Advisor in the dashboard.
Developer step (2026-12-04): migrations pushed via the setup wizard; `supabase migration list --remote` shows all 3 live. Security Advisor result not reported.

## Developer sign-off
- [x] Approved on: 2026-12-04

