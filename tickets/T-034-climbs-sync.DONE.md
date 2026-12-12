---
id: T-034
title: Climbs and wishlist sync, export and deletion
status: DONE
milestone: POST_MVP
complexity: normal
tdd: true
ui: false
review: true
designer_codes: false
external: []
depends_on: [T-033]
completed: 2026-12-05
fix_loops: 1
---
✅ DONE 2026-12-05

# T-034 Climbs and wishlist sync, export and deletion

## Goal
Supabase tables + owner-only RLS for climbs and wishlist; sync like places (T-011, NFR-01); include in JSON export (T-013) and delete_account rpc. Decision: wayfinder/mountains/D-004.DONE.md.

## Acceptance criteria
- [x] Migration: climbs, peak_wishlist; owner-only RLS; checks (notes <= 2000, year sane, peak id form `peak:Q\d+`).
- [x] PGlite tests: owner, stranger, signed-out access.
- [x] Sync: guest rows upload after sign-in; no duplicates, no silent loss; soft delete syncs.
- [x] Export JSON includes climbs + wishlist; delete_account removes them.
- [x] Migration pushed only after developer says yes. (pushed 2026-12-05)

## Plan (Planner if high, else CEO)
- decision: wayfinder/mountains/D-004.DONE.md. pattern: places sync (T-011), export + rpc delete_account (T-013).
- migration: new file in supabase/migrations/: public.climbs (uuid id, user_id, peak_id, year, route, partners, notes, updated_at, deleted), public.peak_wishlist (PK user_id+peak_id, deleted, updated_at). Owner-only RLS (select/insert/update/delete). CHECKs: peak_id ~ '^peak:Q[0-9]+$'; notes char_length <= 2000; year sane (e.g. 1900..current+1, or null); route + partners max length (pick e.g. 200/300, same const in repo). Replace delete_account rpc to also delete climbs + wishlist (or FK on delete cascade, if that is the existing pattern).
- notes length: repo counts UTF-16 units <= 2000 -> code points <= 2000 always, so server char_length check is safe. Document in a comment. Repo also enforces route/partners max.
- sync: extend existing sync service to push dirty climbs/wishlist + pull; guest rows upload after sign-in; soft delete syncs; no dupes (upsert on id / user_id+peak_id).
- export: add climbs + wishlist to JSON export.
- tests (tdd): PGlite owner/stranger/anon + checks + delete_account; Dart sync tests (guest upload, soft delete, no dupes); export test.
- no push to remote; developer approves `npx supabase db push` later.
## Failing tests (Tester, tdd)
- files: supabase/tests/climbs_access.test.mjs (21), test/sync/t034_climbs_sync_test.dart (13), test/app/t034_export_test.dart (4), test/sync/sync_fakes.dart (FakeRemote + climbs/wishes + 4 methods; all sync tests won't compile until build).
- migration: supabase/migrations/20261207000100_m2_climbs.sql
- public.climbs: user_id FK auth.users on delete cascade, id uuid, peak_id, year not null, month, day, route, partners, notes, created_at, updated_at, deleted_at, server_updated_at. PK (user_id,id).
- public.peak_wishlist: user_id, peak_id, created_at, updated_at, deleted_at, server_updated_at. PK (user_id,peak_id).
- CHECKs: peak_id ^peak:Q[0-9]+$; year 1900..now+1; month 1..12; day 1..31 needs month; notes<=2000; route<=200; partners<=300 (char_length). Errors 23514/23502/P0001. Sync trigger same as places. Owner-only RLS, no anon grants. delete_account via FK cascade.
- Dart: RemoteClimb{id,peakId,year,month?,day?,route?,partners?,notes?,createdAt,updatedAt,deletedAt?,serverUpdatedAt?}; RemoteWish{peakId,createdAt,updatedAt,deletedAt?,serverUpdatedAt?}. RemoteStore: upsertClimbs, pullClimbsSince(since,{limit=500}), upsertWishlist, pullWishlistSince. SyncService ctor unchanged; cursors climbsCursorKey='sync_cursor_climbs', wishlistCursorKey='sync_cursor_wishlist'; climbs/wishlist count in OwnerMismatch, hasUnsynced, clearLocal.
- DriftPeaksRepository.maxRoute=200, maxPartners=300 (ArgumentError). buildExport(..., climbs:, wishlist:) -> keys climbs, peak_wishlist; deleted rows excluded; null -> [].
- not covered: real SupabaseRemoteStore; settings_tab export wiring (builder must wire).

## Build notes (Builder)
- migration 20261207000100_m2_climbs.sql: tables, CHECKs, trigger private.owner_rows_sync (same body as places), owner RLS, no anon, index (user_id, server_updated_at), delete via FK cascade, UTF-16 note comment. Not pushed.
- lib/sync/remote_store.dart, sync_service.dart (generic _pull shared w/ places; OwnerMismatch/hasUnsynced/clearLocal incl. climbs+wishlist), supabase_backend.dart (upsert chunks 500; pull uid check).
- lib/data/peaks_repository.dart limits; lib/app/account/export.dart; lib/app/settings/settings_tab.dart export wiring.
- analyze clean; flutter test 622 pass; PGlite 140/140.
- open: real server sync untested until push.
- fix loop 1: drift_places_repository.dart deleteAll covers climbs+wishlist (tombstone signed in, delete guest, same txn); settings_tab_view.dart confirm text "All marks, climbs, years, visits and notes…". flutter test 624 pass.
## Test report (Tester)
- loop 1 FAIL: analyze ok; flutter test 622 pass, 2 fail (test/sync/t034_delete_all_test.dart); PGlite 140/140. Sign-out + account delete clearLocal ok. Settings "Delete all my data" (settings_tab.dart:77) -> DriftPlacesRepository.deleteAll (drift_places_repository.dart:238-260) skips climbs + wishlist. Fix: signed in -> tombstone (deleted_at, updated_at=max(now, old+1ms), dirty=1); guest -> delete rows; confirm text wording. fixer: builder.
- retest after loop 1: PASS. analyze clean; flutter test 624 pass/57 skip; PGlite 140/140; delete_all 2/2 (test unchanged). gap: tombstone fields asserted on climbs only, not wishlist. real server sync untested (not pushed).
## Review verdict (Reviewer)
<!-- VERDICT: PASS | NEEDS_FIXES -->
- VERDICT: PASS. blocking: none. RLS/grants/CHECKs match repo consts; FK cascade for delete_account; upsert keys prevent dupes; newer dirty local wins; wishlist re-add after delete covered. Non-blocking gaps: wishlist tombstone fields not asserted in delete_all; live Supabase untested until push.

## Developer sign-off
- [x] Approved on: 2026-12-05 (with migration push)
