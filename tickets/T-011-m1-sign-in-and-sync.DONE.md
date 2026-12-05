---
id: T-011
title: m1-sign-in-and-sync
status: DONE
milestone: MVP
complexity: high
tdd: true
ui: true
external: [ES5, ES7, ES8]
designer_codes: false
depends_on: [T-008, T-009]
completed: 2026-12-05
fix_loops: 1
---

✅ DONE 2026-12-05

# T-011 m1-sign-in-and-sync

## Goal
Email and Google sign-in (D5). Offline-first sync with no duplicates and no silent loss (NFR-01). Move guest data into the account.
Spec: PLAN_OVERVIEW.md. Context: PROJECT_CONTEXT.md.

## Acceptance criteria
- [x] Guest data moves to the account once.
- [x] Offline edits sync later.
- [x] Two-device conflict test passes.

## Plan (Planner)
Planner (2026-12-04). Decided: "Confirm email" OFF for beta (ES7); app id `com.jathra.app`. ES5/ES7/ES8 done.
- Config `--dart-define-from-file=env.local.json`. `AuthService` + `SyncService` in `AppServices` (bootstrap.dart). Reuse `dirtyRows()`, `markSynced(ids, upTo)`.
- Auth: email signUp / signInWithPassword; Google initialize(serverClientId) -> authenticate() -> signInWithIdToken. Logs via safeError, never the email.
- Sync: push dirty rows (upsert on (user_id, id), idempotent ids), then markSynced. Pull `server_updated_at > cursor - 2 min`, pages of 500, cursor in `meta`. Apply pulled row unless local is dirty and newer. LWW by client updated_at, server wins a tie. Tombstones. Run on sign-in, resume, 5 s after a write, backoff on error. No connectivity package.
- Guest data once: first sign-in with `meta.owner_user_id` null -> set uid, push (rows are dirty). Same uid -> normal sync. Different uid with local data -> OwnerMismatch: push nothing, ask the user. Sign-out: warn on unsynced, then clear rows, owner, cursor.
- Session in SharedPreferences (unencrypted, OK for beta).
## Design (Designer)
UI code (2026-12-04): `lib/app/account/account_views.dart` (`showSignInSheet`, `SignInView`, `AuthErrorText`, `confirmSignOut`, owner-mismatch dialog). Settings Account card (`SettingsTabView` props `accountEmail`, `syncStatus`, `onSignIn`, `onSignOut`); `BackupBanner(onBackUp:)`. No new tokens; new `Ph` icons; `AppTextField` + obscureText/autofill/suffix/onSubmitted. Tests: t011_account_views_test 12; shots `.shots/t11_*.png`.
## Build notes (Builder)
Tests first: `test/sync/*` (36), `test/fixtures/sync_scenarios.json`, `supabase/tests/sync_scenarios.test.mjs` (DB 78/78). API contract: file headers in `lib/sync/` (all exported from `lib/sync/sync.dart`).
Builder (2026-12-04): new `lib/sync/{sync,auth,remote_store,sync_service,supabase_backend}.dart`, `lib/app/account/{sync_controller,sign_in_flow}.dart`, `test/app/t011_wiring_test.dart`. Changed drift_places_repository (`deleteAll` tombstones when owner set), bootstrap (`AppServices.account`), settings_tab, map_tab, main, pubspec (supabase_flutter 2.18.3, google_sign_in 7.2.0, crypto 3.0.8).
- Deviations: owner mismatch = one "OK", new account signs out, no clear, no rows move. Sign-out clears rows only when owner = signed-in uid. Area marks not synced (no server table).
- Open: Google nonce once per app run (phone check). Owner mismatch from a restored session shows only "Sync error". Real Supabase/Google calls need the phone.
- Not tested: sync timing (resume, 5 s, backoff), real Supabase/Google, error-code strings.
Fix loop 1: owner "OK" dialog; `max(now, old + 1 ms)` in setStatus/clear/deleteAll; session checked before run, push, each pull page (`SessionChanged`); store `UserBound`; test/sync/review_fixes_test.dart (3). analyze 0; 529 pass; DB 78/78; APK builds.
- Incident: Tester copied env.local.json into a scratch worktree; deleted, never printed or committed.
## Test report (Tester)
## Review verdict (Reviewer)
Review 1 (2026-12-04): NEEDS_FIXES: owner-mismatch dialog had two choices that did the same thing (fixed in loop 1), plus two small fixes (updatedAt max rule, store uid from session).
Review 2 (2026-12-04): PASS. Nonce verified in package source (SHA-256 to Google, raw to Supabase). 529 pass; DB 78/78. Cosmetic: "Sync error" may show after SessionChanged until the next sync. Accepted: markSynced `upTo` safe while the clock does not go back.

## Developer sign-off
- [x] Approved on: 2026-12-05 (developer: Google sign-in on the phone worked)

