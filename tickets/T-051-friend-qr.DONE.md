---
id: T-051
title: Add friend by QR code
status: DONE   # BACKLOG|PLANNING|DESIGNING|BUILDING|TESTING|REVIEWING|DEV_CHECKIN|DONE|BLOCKED
milestone: POST_MVP  # MVP|POST_MVP
complexity: normal  # normal|high (high = Reviewer runs)
tdd: false
ui: true
review: true
designer_codes: false
external: []
depends_on: [T-046]
completed: 2026-12-12
fix_loops: 1
---
✅ DONE 2026-12-12

# T-051 Add friend by QR code

## Goal
M3 (PLAN_OVERVIEW §6 + "M3 spec"). Show own QR; scan a QR to send a request.

## Acceptance criteria
- [x] QR holds username only; scan result validated
- [x] Camera permission asked on scan only; denial handled
- [x] Scan uses the same request path as username

## Plan (Planner if high, else CEO)
- deps (latest stable, check context7): `qr_flutter` (render), `mobile_scanner` (scan; unbundled ML Kit via gradle property if supported, to keep APK small). CAMERA permission only from scan screen; camera feature not required.
- files: new lib/app/friends/friend_qr.dart (payload encode/parse, pure), own-QR sheet + scan screen in lib/app/friends/; friends_tab.dart adds 2 entry buttons. No DB change.
- payload: `jathra:u:<username>`; parse = exact prefix + `^[a-z0-9_]{3,30}$`; anything else rejected, never sent.
- scan result -> confirm dialog (@name, Cancel first) -> existing `_send()` path (same errors, limits, stale-profile handling). One result per scan; camera stops after.
- tests: parse unit test; widget test with fake/injected scanner: valid -> send(name), invalid -> no send, permission denied -> message.

## Design (Designer)
- entry: `_ProfileState` under `@name`: secondary fullWidth, Ph.qrCode, "My QR code". `_Friends` under "Send request": Gap.x2 + secondary fullWidth, Ph.camera, "Scan QR code" (null while `_busy`). "Send request" stays only primary.
- QR sheet: showGlassSheet "My QR code" > scroll: white plate (Corners.md, padding Gap.x8), QrImageView max 220, modules Palette.bg, ECC M; "@name" pageTitle; "A friend scans this code in Jathra to send you a request." bodySm; centred. semantics image "QR code for @name".
- scan screen: route, AppScaffold("Scan QR code", scroll:false). Expanded preview (ClipRRect Corners.lg, square frame min(280, 70% short side), border Line.focus Palette.ink) + scrollable hint "Point the camera at a friend's Jathra QR code." No Glass over preview; no torch/gallery/share. Preview semantics "Camera view"; starting "Starting camera…" (liveRegion).
- invalid QR: camera on; hint -> Ph.warningCircle "This is not a Jathra friend code." (liveRegion, once per new value). valid: handled flag, stop, pop(name) once.
- confirm: GlassDialog "Send request to @name?" / "They must accept before you are friends." Cancel (secondary, autofocus), "Send request" (primary). OK: check `_current`, `_name.text = name`, `_send()`.
- denied (incl. permanent, one state): Ph.eyeSlash "Camera access is off" / "Allow camera access to scan. If Android does not ask again, open Settings, Apps, Jathra, Permissions." "Try again" (secondary, restarts), "Type a username instead" (text, pops).
- camera error: Ph.warning "Camera did not start" / "Close other camera apps and try again." same 2 buttons.
- no new motion. Ph.qrCode/Ph.camera: codepoints from phosphor_flutter 2.1.0, confirm glyphs render.

## Build notes (Builder)
- files: new lib/app/friends/friend_qr.dart + friend_qr_views.dart; friends_tab.dart; glass_tokens.dart (Ph.qrCode/camera); AndroidManifest.xml (ML Kit install-time meta-data); android gradle.properties (useUnbundled=true); pubspec; test/app/friend_qr_test.dart + scanner_fake.dart
- deps: mobile_scanner 7.5.1, qr_flutter 4.1.0
- results: analyze clean; test -j 2 862 pass (~116 skip); apk debug OK
- not verified: merged manifest + APK size (permission rule), device run. Unbundled ML Kit model may download at first scan (needs Play Services + internet).

## Test report (Tester)
- PASS: analyze clean; test -j 2 865 pass (~116 skip). All 3 criteria pass (fake camera). +3 tests.
- not tested: merged manifest, APK size (permission rule), device run, first-scan model download.
- note: debug-only risk: "Try again" remount may leave preview black (unproven).

## Review verdict (Reviewer)
- loop 1 NEEDS_FIXES: (tester) no T-051 screenshots -> test/app/t051_shots_test.dart; (CEO, fixed) PRIVACY ML Kit bullet lacked installation ID. No code defect.
- re-review: PASS. QR padding also 32 -> 44 (quiet zone). Final gate: analyze clean, test -j 2 865 pass, apk debug OK.
- not verified: real camera scan, merged manifest, release/R8 build, APK size.


## Developer sign-off
- [x] Approved on: auto, developer 2026-12-12 (M3 AUTONOMY)
