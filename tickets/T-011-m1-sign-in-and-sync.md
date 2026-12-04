---
id: T-011
title: m1-sign-in-and-sync
status: BACKLOG
milestone: MVP
complexity: high
tdd: true
ui: true
external: [ES5, ES7, ES8]
designer_codes: false
depends_on: [T-008, T-009]
completed:
fix_loops: 0
---

# T-011 m1-sign-in-and-sync

## Goal
Email and Google sign-in (D5). Offline-first sync with no duplicates and no silent loss (NFR-01). Move guest data into the account.
Spec: PLAN_OVERVIEW.md. Context: PROJECT_CONTEXT.md.

## Acceptance criteria
- [ ] Guest data moves to the account once.
- [ ] Offline edits sync later.
- [ ] Two-device conflict test passes.

## Plan (Planner)
Planner (2026-12-04):
- Blocking Q1: Supabase built-in email sends only to team addresses (~2/h). Proposal: "Confirm email" off for the beta (custom SMTP needs a paid domain).
- Q1 answer (developer 2026-12-04): "Confirm email" OFF for the beta (ES7). Q2 answer: app "Jathra", id `com.jathra.app` (done).
- Blocking Q2: app id is `com.example.summit_tracker`; the Android OAuth client binds to it. Set the final id before ES5 (a later change needs a new client and a new install loses the local DB).
- Deps `supabase_flutter`, `google_sign_in` 7.x. Config via `--dart-define-from-file=env.local.json` (`SUPABASE_URL`, `SUPABASE_ANON_KEY`, `GOOGLE_WEB_CLIENT_ID`). `AuthService` + `SyncService` in `AppServices` (bootstrap.dart). Reuse `PlacesRepository.dirtyRows()`, `markSynced(ids, upTo)`. Replace `signedIn: false` in map_tab.dart:169.
- Auth: email signUp / signInWithPassword; Google `GoogleSignIn.initialize(serverClientId:)` -> `authenticate()` -> `signInWithIdToken(provider: google, idToken)`. Logs via safeError, never the email.
- ES5 (free, no card): Google Cloud project; Auth Platform > Branding (name, support email, External, scopes openid/email/profile, publish or add testers); Clients > Web (redirect `https://<ref>.supabase.co/auth/v1/callback`, ID + secret in password manager); Clients > Android (final app id, debug SHA-1 via keytool; release key in T-014); Supabase Auth > Providers > Google (web ID + secret, skip nonce off); `GOOGLE_WEB_CLIENT_ID` in env.local.json.
- Sync: push dirty rows (upsert on (user_id, id), idempotent ids), then markSynced. Pull `server_updated_at > cursor - 2 min`, pages of 500, cursor in `meta`. Apply pulled row unless local is dirty and newer. LWW by client updated_at, server wins a tie. Tombstones. Run on sign-in, resume, 5 s after a write, backoff on error. No connectivity package.
- Guest data once: first sign-in with `meta.owner_user_id` null -> set uid, push (rows are dirty). Same uid -> normal sync. Different uid with local data -> OwnerMismatch: push nothing, ask the user. Sign-out: warn on unsynced, then clear rows, owner, cursor.
- Required fix: `deleteAll` must write tombstones when signed in.
- Tests first: guest once; owner mismatch blocks; offline keeps dirty; edit during push stays dirty; pull keeps newer dirty local; tombstones both ways; double push = one row; cursor overlap; deleteAll syncs deletes; sign-out wipes; auth error mapping. Two-device: 2 in-memory drift DBs + `FakeRemote`, both orders; shared `test/fixtures/sync_scenarios.json` with the PGlite trigger test.
- Non-blocking: needs `ui: true` (sign-in screen, sign-out warning). Session in SharedPreferences (unencrypted, OK for beta). Unchecked: skip nonce for google_sign_in 7.x.
## Design (Designer)
## Build notes (Builder)
## Test report (Tester)
## Review verdict (Reviewer)

## Developer sign-off
- [ ] Approved on:

