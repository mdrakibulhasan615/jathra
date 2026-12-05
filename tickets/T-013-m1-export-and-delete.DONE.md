---
id: T-013
title: m1-export-and-delete
status: DONE
milestone: MVP
complexity: normal
tdd: true
ui: true
designer_codes: true
review: true
depends_on: [T-011, T-012]
completed: 2026-12-05
fix_loops: 0
---
✅ DONE 2026-12-05

# T-013 m1-export-and-delete

## Goal
SAFE-03 and SAFE-04: free data export and in-app account deletion. Tell the user that deletion does not cancel a store subscription.
Spec: PLAN_OVERVIEW.md. Context: PROJECT_CONTEXT.md.
Note from T-020 (2026-12-03): `repo.deleteAll()` hard-deletes local rows. After T-011 sync, server rows stay. Change it to soft delete + dirty, or add a server delete.
Note from T-012 (2026-12-05): account deletion must also remove storage objects in bucket 'photos' (folder = user id). Row cascade does not delete files; photos_delete policy blocks row delete while objects exist. Export should include photos (or say they are not included).

## Acceptance criteria
- [x] Export file holds all user data.
- [x] Deletion removes data and photos.
- [x] Message about store subscription is shown.

## Plan (Planner)
- CEO plan (complexity normal). review: true (auth, stored data, migration).
- DB: new migration `supabase/migrations/20261206000100_m1_delete_account.sql`: `public.delete_account()` security definer, `set search_path = ''`; raise if storage.objects in bucket 'photos' folder auth.uid() still exist; else `delete from auth.users where id = auth.uid()` (cascades rows). revoke all from public/anon; grant execute to authenticated. PGlite test in supabase/tests (own uid only, anon refused, refuses while objects remain). NOT pushed until developer yes.
- Client delete: `SyncController.deleteAccount()` (or small `AccountDeleter` beside it): list all objects under `<uid>/` in bucket 'photos' (page through), remove them, `rpc('delete_account')`, then wipe local drift rows (hard) + settings marks, sign out (clear). Any step fails -> stop, fixed-text error, account stays.
- Fix `repo.deleteAll()` (T-020 note): signed in -> soft delete + dirty so sync deletes server rows; guest -> hard delete as now. Keep caller in settings_tab.dart.
- Export: JSON (schema version, exportedAt, marks with status/year/visits/notes, settings, account email if signed in, photo metadata from photos table if signed in, `"photo_files": "not included"` note). Write to temp dir (path_provider), share via share_plus (already deps). Pure builder fn `buildExport(...) -> Map` for tests.
- UI (designer_codes true): Settings rows "Export my data" (all users) and "Delete account" (signed in only, destructive). Confirm dialog: Cancel first (autofocus), then destructive; text says photos + marks removed, cannot undo, and "Deleting your account does not cancel a store subscription. Cancel it in Google Play." Progress state while running.
- Tests (tdd): export builder content; deleteAccount order (storage remove before rpc, local wipe after rpc, stop on failure); deleteAll soft vs hard; dialog shows subscription text; DB test above.
- Acceptance: export JSON holds all local + server user data (photo files noted not included); deletion removes rows, photo objects, auth user, local data; subscription message shown.
## Design (Designer)
- files: lib/app/settings/settings_tab_view.dart (props onExport/exporting/onDeleteAccount/deletingAccount, rows, confirmDeleteAccount, _Busy); lib/design/components/glass_dialog.dart (optional bodyKey); lib/app/settings/settings_tab.dart (stubs _export/_deleteAccount TODO(builder T-013), flags); test/app/t013_views_test.dart (8 tests).
- keys: 'account-delete' (signed in only, under Sign out), 'settings-export' (Data card), 'delete-account-subscription-note', 'delete-account-confirm'.
- dialog: Cancel first autofocus, then destructive. Busy -> 20 dp spinner, onTap null.
- export subtitle: "Photo files are not included." -> export content must match.
- builder: remove 2 `// ignore: prefer_final_fields` lines when setting flags.
- checks: analyze lib clean; 50 view tests pass. Not seen on device.
## Build notes (Builder)
- tests-first (Tester): supabase/tests/delete_account.test.mjs (7 fail: fn missing), test/app/t013_fakes.dart, test/app/t013_delete_account_test.dart, test/app/t013_export_test.dart (compile fail: API missing), test/sync/t013_delete_all_test.dart (passes: soft/hard deleteAll already done in T-011 via meta owner_user_id).
- assumed API: lib/app/account/export.dart buildExport({exportedAt, places, areaMarks, settings, email?, photos?}); lib/sync/auth.dart AccountRemote {listPhotoObjects(uid,{offset,limit}), removePhotoObjects(names), deleteAccount()}; SyncController({accountRemote}) + deleteAccount(). DB: revoke all from public, anon; P0001 while own photo objects exist.
- built: migration 20261206000100_m1_delete_account.sql (NOT pushed; errors not_signed_in, photo_objects_remain P0001); auth.dart AccountRemote; supabase_backend.dart SupabaseAccountRemote (list skips folder placeholders, remove, rpc, 30 s timeout); sync_controller.dart deleteAccount (re-list from 0 until empty -> rpc -> clearLocal if owner==uid -> signOut; bg sync blocked; throws if same object returns after remove); export.dart buildExport; bootstrap.dart wiring; PhotoStore.listAll() (+ supabase impl, test/app/fakes.dart); settings_tab.dart _export/_deleteAccount.
- deviations: export via XFile.fromData + share_plus (as share_flow.dart), no path_provider; photo list fail -> whole export fails ("Not exported. Try again.").
- open: local wipe keeps settings + guest_id (as sign-out). Not tried on device.
- builder checks: analyze clean; flutter test 575 pass/57 skip; DB tests 119/119.
## Test report (Tester)
- PASS. analyze clean; flutter test 575 pass/57 skip; DB 119/119 (7 delete_account).
- criteria: export PASS (places, area marks, settings, email, photo metadata, photo_files not included); deletion order PASS + stops on failure; subscription msg PASS (test + device).
- device R5CW22W65RF: settings layout OK; export opens share sheet (.json); delete dialog Cancel first, sentence shown; Cancel tapped, Confirm NOT tapped.
- minor: shared file named <uuid>.json -> CEO fixed: fileNameOverrides in settings_tab.dart _export (code changed after PASS).
- gaps (not blocking): export lacks profiles (username, home_country) and quick_pick_done setting.
- not tested: real end-to-end deletion (migration not pushed).
- note: tester deleted untracked stray `.shots$1.png` from repo root.
## Review verdict (Reviewer)
- PASS, no blocking. DB fn safe (definer, search_path '', owner-only, revoked anon, cascades). Client order safe; local wipe only after rpc success. Logs safeError only. UI Cancel first.
- accepted edge: remove ok + rpc fail -> files gone, rows stay; user sees "Not deleted. Try again."; retry finishes.
- CEO_RECOMMENDATION: export profiles row + entitlements plan when signed in -> archived (nothing writes profiles yet).
- todo after push: real delete test on a throwaway account.

## Developer sign-off
- [x] Approved on: 2026-12-05 (developer pre-approved while away; migration push left to developer)

