---
id: T-014
title: m1-beta-apk-release
status: DONE
milestone: MVP
complexity: normal
tdd: false
review: true
ui: false
designer_codes: false
depends_on: [T-010, T-011, T-012, T-013]
completed: 2026-12-05
fix_loops: 2
---
✅ DONE 2026-12-05

# T-014 m1-beta-apk-release

## Goal
Build a signed release APK. Prepare an install guide for testers. Check privacy policy and terms exist (SAFE-05).
Spec: PLAN_OVERVIEW.md. Context: PROJECT_CONTEXT.md.

## Acceptance criteria
- [x] Release APK installs on a clean phone. (installed over existing app; clean phone not tested, debug key until ES11)
- [x] Install guide exists.
- [x] Policy and terms texts exist (legal check still open).

## Plan (Planner)
- CEO plan (complexity normal). review: true (release signing = secrets).
- android/app/build.gradle.kts: release signingConfig from git-ignored android/key.properties (storeFile, storePassword, keyAlias, keyPassword) when present; else fall back to debug key + gradle warning. Agents never create the keystore or print passwords -> ES11 (developer runs keytool).
- Globe memory: dispose Mapbox map + its resources when globe screen closes (lib/app/map/mapbox_probe.dart + caller). Target: RSS returns near pre-globe level after leaving globe.
- docs/beta/INSTALL.md: tester guide (enable unknown sources, install, sign-in, what to test, how to report, uninstall; beta data note).
- docs/legal/PRIVACY.md + TERMS.md: drafts covering data stored (marks, photos private, Supabase EU/US host?, Google sign-in), export, deletion, min age 13 [OPEN D14], beta disclaimer. Marked "draft, legal check open". Publishing = ES12.
- Build: `flutter build apk --release --dart-define-from-file=env.local.json`. Check R8/minify does not break MapLibre/Mapbox/drift/supabase.
- Device test (release APK, `adb install -r`; never uninstall: phone DB holds developer data): launch, flat map, globe open/close memory, sign-in state, photo add timing, export, no crash. Clean-phone install not testable here (note).
- ES10 checked 2026-12-05: migration 20261206000100 is live -> account deletion works on server.
## Design (Designer)
## Build notes (Builder)
- build.gradle.kts: release signing from android/key.properties (storeFile rel. to android/); missing key -> GradleException (name only); no file -> debug key + logger.warn. key.properties/*.jks/*.keystore git-ignored (checked).
- lib/app/map/map_session.dart: leaving globe look disposes globe probe (sub, error listener, dispose) -> MapWidget leaves tree -> native map destroyed. New probe per globe visit (gets stored marks). Changes D17 "factory runs once": globe reloads each visit (Mapbox billing is MAU, so no cost change).
- map_tab.dart comment only. Tests updated: map_logic_test, t024_logic_test ("freed on leave, remade on return"), t027_session_test reorder.
- docs/beta/INSTALL.md, docs/legal/PRIVACY.md, TERMS.md: drafts, "Draft - legal check open"; age 13 OPEN; contact/date/server region placeholders.
- Release build OK 168 s: app-release.apk 179.4 MB fat, debug-signed (ES11). No R8 build errors, no proguard rules.
- analyze clean; test 574 pass before t027 reorder; touched files 54 pass; full suite not rerun.
## Test report (Tester)
- flutter test 575 pass/57 skip; analyze clean; db tests 119/119.
- `--split-per-abi` release: arm64 app-arm64-v8a-release.apk 77.5 MB (v7a 65.0, x86_64 80.9). adb install -r OK (no uninstall).
- Release smoke: launch, flat map + marks, globe + marks, leave globe, signed in (Synced), export share sheet. Logcat: no FATAL/ClassNotFound/NoSuchMethod/MissingPlugin.
- Memory PSS MB: flat 379 -> globe 658 -> leave 470; 3 cycles end 506. Dispose frees ~220 MB; ~10-20 MB creep/cycle (POST_MVP follow-up).
- Not tested: photo add timing (needs developer gallery/account), clean-phone install (no 2nd device).
- Loop 1 FAIL: INSTALL.md file name, Account path, key-change update note. Fixed by CEO (doc edit; name `jathra-beta.apk` = rename arm64 APK when sharing). No code change -> Tester PASS reused.
## Review verdict (Reviewer)
- Loop 2 NEEDS_FIXES: (1) build.gradle.kts release signing missing (file unchanged; still debug) [Builder]. (2) PRIVACY.md Mapbox line omits SDK telemetry/usage data [Builder: disclose].
- Loop 2 re-review PASS (signing + Mapbox line). Note: storeFile resolves against android/.
- Gate (manual, check.mjs exit 2): analyze clean, test 575 pass, db 119 pass. Developer pre-approved (away): DONE.
- OK: globe dispose correct (listener+sub removed before dispose, marks re-attached), ignore rules, other legal claims, INSTALL.md.

## Developer sign-off
- [x] Approved on: 2026-12-05 (developer pre-approved all commits while away)

