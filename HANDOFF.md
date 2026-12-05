# HANDOFF: M1 (MVP) done -> next

## Done (M1 MVP, 2026-12-05, checkpoint tag `checkpoint-m1-done`)
- Works: guest country logging, email + Google sign-in, offline-first sync, private photos (metadata strip, limits), free JSON export, in-app account deletion (server rpc live, ES10 done), glass UI.
- T-014: release signing from android/key.properties (debug key fallback), globe disposed on leave (~220 MB freed), docs/beta/INSTALL.md, docs/legal/PRIVACY.md + TERMS.md drafts.
- Tester APK: `flutter build apk --release --split-per-abi --dart-define-from-file=env.local.json`; share arm64 file renamed `jathra-beta.apk` (~78 MB).
- Milestone review PASS. Android backup + device transfer off (data_extraction_rules.xml). Deferred: globe memory creep, photo add timing, Locate button.

## Next
- Developer gate (MVP rule): change the MVP, or start POST_MVP. CEO pick: run the beta first (ES11, ES12), collect tester feedback, then M2.
- M2 Mountains (PLAN_OVERVIEW.md §4, §12): no tickets yet -> load `ceo-intake` for M2 tickets.
- Open decisions: D14 (lifetime purchase, trip limits, min age 13 proposed, challenge/rank rules, logo), D15 legal check, D17/D18 Mapbox card.
- External steps: ES10 test delete on a throwaway account; ES11 release keystore + key.properties; ES12 publish policy/terms after legal check, share APK with 12+ testers. Fill placeholders in docs (contact email, date, server region).

## Read first
- PROJECT_CONTEXT.md, LESSONS.md, then PLAN_OVERVIEW.md §4 and §12 for M2.

## Watch out
- Keystore made with ES11 changes the signature: testers on the debug-key APK must uninstall (local-only data lost). Do ES11 before the first tester share.
- Phone DB holds developer data: never uninstall or clear data on R5CW22W65RF.
- Email "Confirm email" is OFF (beta only).
- Mapbox 100 MAU cap: every tester who opens the globe counts.
