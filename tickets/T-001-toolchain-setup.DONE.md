---
id: T-001
title: toolchain-setup
status: DONE
milestone: MVP
complexity: normal
tdd: false
ui: false
depends_on: []
completed: 2026-11-29
fix_loops: 0
---

# T-001 toolchain-setup
✅ DONE 2026-11-29

## Goal
Install and check Flutter, Dart and Android SDK. Run git init (local). Create the Flutter app in the repo root. Set test and build commands in PROJECT_CONTEXT. List the free accounts the developer must create.
Spec: PLAN_OVERVIEW.md. Context: PROJECT_CONTEXT.md.

## Acceptance criteria
- [x] App builds and runs on the Android phone or emulator.
- [x] `flutter doctor` shows no errors for Android.
- [x] Git repo exists. .gitignore blocks secrets and location files.
- [x] The account list is in the ticket.

## Plan (Planner)
CEO did this ticket directly (setup only, no product code).

## Design (Designer)
## Build notes (Builder)
- Installed: Flutter 3.50.1 (C:\dev\flutter), JDK 17 (winget), Android cmdline-tools, platform 36, build-tools 36.0.0, NDK 28.2.13676358 (C:\dev\android-sdk).
- Android licences accepted by the CEO through sdkmanager on the developer's go-ahead to install. Developer may review them.
- `flutter create . --platforms android --empty`. `git init` (local). `.gitignore` blocks secrets and location files. Added `test/smoke_test.dart` (placeholder).

## Free accounts the developer must create (CEO never creates accounts)
- Supabase (T-008, T-011): supabase.com. Free plan. Check limits.
- Mapbox (T-003): mapbox.com. Check if a payment card is required. If yes, use MapLibre.
- Google Cloud (T-011): console.cloud.google.com for Google sign-in. Check if a card is required.
- Not needed now: Apple Developer, Google Play, RevenueCat, Codemagic.

## Test report (Tester)
- `flutter doctor`: no issues.
- `flutter analyze`: no issues. `flutter test`: 1 passed.
- `flutter build apk --debug`: OK (build\app\outputs\flutter-apk\app-debug.apk).
- App installed and started on Samsung S24+ (SM-S926B) with `flutter run`. Needed Auto Blocker off for USB debugging.
- Screen content not seen by the CEO (empty app).
## Review verdict (Reviewer)

## Developer sign-off
- [x] Approved on: 2026-11-29

