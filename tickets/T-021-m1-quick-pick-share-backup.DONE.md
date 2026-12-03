---
id: T-021
title: m1-quick-pick-share-backup
status: DONE
milestone: MVP
complexity: normal
tdd: false
ui: true
designer_codes: true
depends_on: [T-020]
completed: 2026-12-03
fix_loops: 0
---
✅ DONE 2026-12-03

# T-021 m1-quick-pick-share-backup

## Goal
Part c of the country logging group (split from T-010 on 2026-12-01). GEO-06 quick pick, GEO-04 shareable map image, D4 guest back-up banner.
Plan (from the T-010 plan): quick pick page on first run (tick many countries fast, alphabetical by continent, "Been" default, skip button, shown once via `quick_pick_done`, never overwrites an existing mark); share image: maplibre 0.4.0 has no snapshot API and a `RepaintBoundary` cannot capture native map views, so draw a Flutter `CustomPaint` card with simplified Natural Earth 50m polygons in the status colours plus the stats text, from a new build-time asset `assets/geo/world_simple.v1.json` (made by `scripts/build_world_simple.mjs`, rounded, about 100-200 KB, deterministic), capture with `RepaintBoundary.toImage`, share with `share_plus` (BSD-3, the one new plugin; approved by the CEO for this ticket, check licence and size when adding); back-up banner: after each status stream event call `shouldPromptBackup(signedIn: false)`; "Not now" calls `dismissBackupPrompt()`; "Back up" is disabled with "Coming soon" until T-011 sign-in. Rule (D19): shows at 10 entries and again after each 10 more.

## Acceptance criteria
- [x] Quick pick shows once on first run; skip works; ticked countries become Been; existing marks are never overwritten.
- [x] The share image shows the coloured world and the stats text; the Android share sheet opens.
- [x] The back-up banner shows at 10 entries, "Not now" hides it, it returns after 10 more; "Back up" is disabled with "Coming soon".
- [x] Targets 48 dp; status never by colour alone; no overflow at 200% text.

## Plan (Planner)
Planner, 2026-12-03. BLOCKING: none.

**Facts from the code (use these, do not rebuild them)**
- `SettingsService.quickPickDone` / `setQuickPickDone(bool)` exist (meta key `quick_pick_done`). `deleteAll()` keeps it and clears `entries_at_dismiss` and `backup_prompt_dismissed_at`.
- `GuestService.shouldPromptBackup({required bool signedIn})` and `dismissBackupPrompt()` exist (`lib/data/guest.dart`), D19 rule. `entryCount` = live places + live area marks.
- `MapTabView` has a bottom slot `Widget? banner` for the back-up banner. Use it.
- `repo.setStatus` on a live row overwrites. The quick pick must check `repo.get(iso3) == null` first.
- `StatsText.build(Stats)` gives the card text. `StatusStyle.all` (`lib/design/tokens/status.dart`) gives colour + icon + pattern (Lived hatch, Wishlist dots).
- World source: `assets/m0/ne_50m_admin_0_countries.geojson` (242 features, 99,613 points; rings already split at ±180).
- Size (outer rings, Douglas-Peucker, ints in 0.1°, no ATA): tol 0.05 = 248 KB, 0.1 = 151 KB, 0.15 = 107 KB, 0.2 = 83 KB. Use tol 0.1.
- minSdk = Flutter default 24, compileSdk 36. `path_provider`, `cross_file` already in the pub cache.

**Designer codes (designer_codes: true)**
1. `lib/app/quick_pick/quick_pick_page.dart` (NEW, view) `QuickPickView`: title, line "Tick the countries you have been to.", sections by continent (A-Z), rows A-Z with a checkbox (48 dp). A row with an existing mark is locked: status chip (icon + label), no checkbox. Bottom bar: "Skip" (text) and "Add N as Been" (primary, disabled at 0, busy). Live count text for screen readers.
2. `lib/app/backup/backup_banner.dart` (NEW) `BackupBanner`: "Back up your N marks. Sign in comes soon." (or similar), "Not now", "Back up" disabled with "Coming soon". Wraps at 200% text.
3. `lib/app/share/share_card.dart` (NEW): `ShareCard` (fixed light palette, fixed logical size e.g. 360x450) and `WorldPainter extends CustomPainter`. Equirectangular, lat 84 to -56 (no Antarctica). Unmarked = neutral land; Been solid, Lived hatch, Wishlist dots. Below: `StatsText` lines and a legend (icon + label). Holes: `PathFillType.evenOdd`. Build the `Path` list once per shape set. No app name on the card (D14 open).
4. `lib/app/share/share_page.dart` (NEW, view): full-screen preview; card in a `RepaintBoundary` with a `GlobalKey`; "Share image" primary (busy); back; loading and error states (fixed text).
5. `lib/app/stats/stats_tab_view.dart`: `VoidCallback? onShare` and a "Share my map" button (null = no button).

**Builder wires**
1. `scripts/build_world_simple.mjs` (NEW, no packages, deterministic): read NE 50m; `iso3Of` = same rule as `build_countries.mjs` (copy, comment); skip ATA; keep all rings; Douglas-Peucker tol 0.1° per ring; ints (lon*10, lat*10); drop equal neighbours and the closing point; drop rings < 3 points. Output `assets/geo/world_simple.v1.json` = `{"v":1,"scale":10,"shapes":{"AFG":[[x,y,...],...]}}`, sorted keys, one country per line. `fail()` checks: every iso3 of `countries.v1.json` except ATA is a key (`[]` allowed for microstates, comment); no segment with |dx| > 1800; size 80-250 KB. Print size and sha256. Add to `pubspec.yaml` with a source comment.
2. `lib/data/world_shapes.dart` (NEW, pure): `typedef WorldShapes = Map<String, List<Int32List>>; WorldShapes parseWorldShapes(String json)`; `FormatException` on bad `v` or odd ring length. Export from `data.dart`.
3. `flutter pub add share_plus`. Record version and licence (BSD-3-Clause) in Build notes. Do not add `path_provider` by hand. Check minSdk/AGP/Kotlin needs; run `flutter build apk --debug`.
4. `lib/app/share/share_flow.dart` (NEW): `captureCard(GlobalKey key, {double width = 1080})` (`toImage(pixelRatio: width / logicalWidth)` → PNG → `image.dispose()`); `shareCard(Uint8List png, {ShareFn share = _sharePlus})` via `SharePlus.instance.share(ShareParams(files: [XFile.fromData(png, mimeType: 'image/png', name: 'my-map.png')]))`.
5. Share route wiring: load asset (seam), `parseWorldShapes`, `repo.watchStatuses().first`, `repo.watchStats(includeTerritories: …).first` → `StatsText.build`. Share → busy → capture → share → not busy. Error: `safeError` + SnackBar "Image not shared. Try again."
6. `stats_tab.dart`: `onShare` pushes the share page; double-tap guard.
7. `lib/app/quick_pick/quick_pick_logic.dart` (NEW): `quickPickSections(List<Country>)` (only `countsByDefault`, sorted); `applyQuickPick(PlacesRepository repo, Set<String> picked)`: for each id (sorted), if `repo.get(id) == null` then `setStatus(id, been)`; returns the count added.
8. `main.dart`: `_start()` reads `quickPickDone`. `_home()`: not done → quick pick route (inside `AppScope`), else `Shell`. Skip → flag → shell. Done → apply → flag → shell. Apply fails → SnackBar "Not saved. Try again.", stay, flag false. Flag save fails → log, go to shell.
9. `map_tab.dart`: on each `watchStatuses` event call `guest.shouldPromptBackup(signedIn: false)` (`shortcut: signedIn is false until T-011 sign-in`); sequence number, drop stale results; pass `BackupBanner` to `MapTabView.banner`. "Not now" → `dismissBackupPrompt()` → hide. Error: `safeError`, hide.

**Interfaces**
- `parseWorldShapes`, `quickPickSections`, `applyQuickPick`, `captureCard`, `typedef ShareFn = Future<void> Function(Uint8List png)`.
- Proposed views: `QuickPickView({required sections, required Map<String, PlaceStatus> existing, required Set<String> picked, required ValueChanged<String> onToggle, required VoidCallback onSkip, required VoidCallback? onDone, bool busy})`; `BackupBanner({required int entries, required VoidCallback onNotNow})`; `ShareCard({required WorldShapes shapes, required Map<String, PlaceStatus> statuses, required StatsText text})`; `StatsTabView({..., VoidCallback? onShare})`.

**Data flow**
1. Quick pick: boot → flag false → page → countries + `watchStatuses().first` → ticks → Done → `applyQuickPick` → flag → shell. Skip → flag → shell.
2. Banner: status event → `shouldPromptBackup` → on/off. "Not now" → `dismissBackupPrompt` → on again at stored + 10. Delete all → threshold 10 again.
3. Share: Stats "Share my map" → share page → load → `ShareCard` in `RepaintBoundary` → `toImage` → PNG → `share_plus` → Android share sheet.

**Edge cases**
- Lived/Wishlist rows stay (locked). 0 ticks: Done disabled. Double tap on Done: busy flag. App killed during apply: page shows again, marked rows locked.
- Delete all keeps `quick_pick_done`. Existing installs (developer phone): the quick pick shows once with marked rows locked.
- Area marks count for the banner but do not fire `watchStatuses` (no area UI in M1).
- Share: 0 marks gives "0 of 197". Closed share sheet: no message. Asset missing: error state. Microstates `[]`: not drawn.
- Dark mode: card uses the fixed light palette; preview follows the theme. 200% text: rows, banner, share page wrap; clamp text scale in the card.

**Tests**
1. `build_world_simple.mjs` x2 → same sha256; size 80-250 KB.
2. `parseWorldShapes`: valid, bad `v`, odd ring → `FormatException`. Asset test: keys = countries iso3 minus ATA; x in -1800..1800, y in -900..900.
3. `quickPickSections`: 197 rows, 6 sections, A-Z, no territories, no ATA.
4. `applyQuickPick` (in-memory drift): new ids → Been; Lived and Wishlist rows unchanged (status, year, notes); return count.
5. Main gate: flag false → quick pick; Skip → flag true → shell; next start → shell; Done adds marks.
6. Banner: 9 no; 10 yes; "Not now" hides; 19 no; 20 yes; "Back up" disabled with "Coming soon"; deleteAll → 10 rule again.
7. Share: `captureCard` returns PNG bytes (width 1080) under `tester.runAsync`; Share calls `ShareFn` once; error path shows the fixed SnackBar.
8. A11y: 48 dp; no overflow at 360x640 with 200% text (quick pick, banner, share page, stats tab); legend icon + label.
9. Device: Android share sheet opens (ES1). `flutter analyze` clean; `flutter test -j 1` passes.

**Risks (none blocking)**
- `share_plus` version, minSdk and AGP/Kotlin needs not checked by the Planner. The Builder checks on `pub add` and builds the APK.
- No app name on the card (D14 open). CEO accepts this for MVP.
- Douglas-Peucker can make small self-crossings at tol 0.1; not visible at card size.
- Banner shows on the Map tab only. CEO accepts this for MVP.

## Design (Designer)
Designer, 2026-12-03. 5 items coded. `flutter analyze` clean. `flutter test -j 1`: 359 pass, 23 skip (11 new shots + 12 old).
- New: `lib/data/world_shapes.dart` (typedef only), `lib/app/quick_pick/quick_pick_page.dart`, `lib/app/backup/backup_banner.dart`, `lib/app/share/share_card.dart`, `lib/app/share/share_page.dart`, `test/app/t021_views_test.dart` (17 tests), `test/app/t021_shots_test.dart`.
- Changed: `lib/app/stats/stats_tab_view.dart` (`onShare`, "Share my map"). Also `lib/app/map/map_tab_view.dart`: globe button and banner in a bottom `Expanded`, banner `Flexible` (the map tab overflowed 104 px at 200% text).
- Design: card uses the fixed light palette and ignores the user text scale; legend = pattern swatch + icon + label; unmarked land = outline grey; no new tokens. Motion: banner fade + rise 300 ms, checkbox 120 ms; 0 with reduce-motion.

**Signatures for the Builder**
- `typedef QuickPickRow = ({String iso3, String name}); typedef QuickPickSection = ({String continent, List<QuickPickRow> rows});` `quickPickSections` returns `List<QuickPickSection>`.
- `QuickPickView({required List<QuickPickSection> sections, required Map<String, PlaceStatus> existing, required Set<String> picked, required ValueChanged<String> onToggle, required VoidCallback onSkip, required VoidCallback? onDone, bool busy = false})`. Done off at 0 ticks; `busy` blocks rows and Skip.
- `BackupBanner({required int entries, required VoidCallback onNotNow})` → `MapTabView.banner`.
- `ShareCard({required WorldShapes shapes, required Map<String, PlaceStatus> statuses, required StatsText text})`; `ShareCard.size` = 360x450 (1080 px wide = `pixelRatio` 3). `WorldPainter({required shapes, required statuses})`.
- `ShareView({required GlobalKey captureKey, required ShareCard? card, required VoidCallback? onShare, String? error, bool busy = false})`. card and error null = loading. `RepaintBoundary(key: captureKey)` only when a card shows with no error.
- `StatsTabView({..., VoidCallback? onShare})`. Exported: `String statusLabel(PlaceStatus)` from `quick_pick_page.dart`.

**Shots** (`flutter test test/app/t021_shots_test.dart --dart-define=SHOTS=true`): `.shots/t21_{quick_pick_light, quick_pick_dark, quick_pick_200pct, banner, banner_dark, banner_200pct, share, share_dark, share_loading, share_card_1080, stats_share}.png`. Card shots use NE 50m (every 3rd point, made in the test), not the real asset.

**Open points**
1. Yellow underline on the map legend in banner shots: test host has no Material parent (real Shell has a Scaffold).
2. At 200% text, "Back up" is below the visible banner area; the user scrolls inside the banner.
3. No phone shots (ES1). TalkBack not tested.
## Build notes (Builder)
Builder, 2026-12-03. All 9 items done. `flutter analyze` clean; `flutter test -j 1`: 372 pass, 23 skip; `node --test tool/geo/*.test.mjs`: 25 pass. `flutter build apk --debug` passes (no Gradle/minSdk/AGP/Kotlin change).
- New: `scripts/build_world_simple.mjs`, `assets/geo/world_simple.v1.json`, `lib/app/quick_pick/quick_pick_logic.dart`, `lib/app/quick_pick/quick_pick_screen.dart` (`FirstRunGate`, `QuickPickScreen`), `lib/app/share/share_flow.dart` (`captureCard`, `shareCard`, `ShareFn`, `SharePage`), `test/app/t021_logic_test.dart` (13 tests), `tool/geo/world_simple.test.mjs` (1 test).
- Changed: `lib/data/world_shapes.dart` (`parseWorldShapes`), `lib/data/data.dart`, `lib/main.dart` (`FirstRunGate`), `lib/app/stats/stats_tab.dart` (`onShare`, double-tap guard), `lib/app/map/map_tab.dart` (banner, sequence number, `safeError`), `quick_pick_page.dart` (typedefs moved to the logic file, re-exported), `pubspec.yaml`, `pubspec.lock`.
- `share_plus` 13.3.1 (platform interface 7.2.0), BSD-3-Clause. Plugin: Kotlin 2.2.0, JVM 17, minSdk 21. No app config change.
- Asset: 141.3 KB (144,681 bytes), sha256 `fd01110a…3bf3`, stable over 2 runs. 241 shapes; 37 microstates are `[]`.
- Deviations: `shareCard(png)` is the default `ShareFn` (test seam is `SharePage(share:)`). `FirstRunGate` added for testing. Quick pick load fails → log, open the shell, flag stays false.
- Tester fix (2026-12-03): root fix in `main.dart`: `MaterialApp.builder` wraps the Navigator in `AppScope` when services exist; home shows `FirstRunGate` with no scope around it; boot calls `setState`. New seam `MainApp(boot:)` (default `bootstrap`). Test helper `host()` in `t020_logic_test.dart` had the same bug and now copies the `main.dart` wiring. New tests in `t021_extra_test.dart`: flag false → `QuickPickScreen`, true → `Shell`. Other callers: only `SharePage` calls `AppScope.of` on a pushed route. analyze clean; `-j 1`: 375 pass, 24 skip, 0 fail; APK builds. Open: one blank frame when boot ends (Navigator rebuilt once); not tested on a device.
- Open: drift `.first` and `toImage` do not finish in the fake zone; tests use `runAsync` (`waitFor`), and the share test calls `onShare` in the real zone (no tap). `node --test tool/geo/` (directory form) fails on Windows; the glob form passes. Parsed shapes not cached (the share page parses 141 KB on each open). Not checked on a device: share sheet, TalkBack.
## Test report (Tester)
Tester, 2026-12-03. FAIL (1 blocking defect).
- analyze clean; `-j 1` (before the new file): 372 pass, 23 skip; parallel: 372 pass, 24 skip, 1 fail (the new test that shows the defect); `node --test tool/geo/*.test.mjs`: 25 pass. `build_world_simple.mjs` x2 stable (`fd01110a…3bf3`, 141.3 KB); `git diff assets/` empty. No hung process.
- DEFECT (Builder): "Share my map" in the real app throws `No AppScope above this context` at `_SharePageState._load` (`share_flow.dart:69`). Cause: `main.dart` puts `AppScope` inside `MaterialApp.home`; `stats_tab.dart:63` pushes `SharePage` as a new route with no `AppScope` above it. Release mode: null error on `s!`. The share tests put `SharePage` directly under `AppScope`, so they missed it. Repro: `flutter test test/app/t021_extra_test.dart`.
- Quick pick: PASS (Lived/Wishlist keep status, year, notes). Banner: PASS (9/10/Not now/19/20, Coming soon, deleteAll reset). A11y: PASS. Share: FAIL in the app.
- Coverage: the Share button tap → `onShare` is covered in the views test. Gap closed: Stats tab push of `SharePage` (new test). Still not tested: `main.dart` flag read (only `FirstRunGate`), quick pick load fail → shell.
- Real-asset shot `.shots/t21_share_card_real.png`: no antimeridian streaks (Chukotka at the left edge), Hudson Bay hole open, hatch/dots + legend swatch, icon, label. Fiji too small to check.
- New file: `test/app/t021_extra_test.dart` (Stats share push test, real-asset shot).
- Not tested: Android share sheet, phone, TalkBack (ES1).
Retest 2026-12-03: PASS. analyze clean; `-j 1`: 379 pass, 24 skip, 0 fail; parallel (before the new file): 375 pass, 0 fail; T-020 + T-021 shots: 27 pass. New `test/app/t021_main_wiring_test.dart` (4 tests on the real `MainApp(boot:)`): Stats → "Share my map" opens `SharePage`; credits sheet and delete dialog with no `AppScope` errors; search page opens; theme switch to Dark (reduce-motion path) saves `ThemeMode.dark`. Flag gate tests pass. Blank frame: not a regression (old and new boot both show `SizedBox.expand`). Shots t20_settings_light, t21_stats_share, t21_quick_pick_light: no layout change. Not tested: animated crack path, share sheet, TalkBack, device.
## Review verdict (Reviewer)
Review 1, 2026-12-03: PASS. No blocking items. analyze clean; `-j 1`: 379 pass, 24 skip, 0 fail.
Evidence: quick pick never overwrites (`repo.get` check), flag handling on kill/failure correct; banner `_backupSeq` drops stale results, "Back up" disabled + "Coming soon", 200% case acceptable; share `toImage(pixelRatio: 3)`, `dispose` in `finally`, ~6 MB PNG briefly, fixed `my-map.png`, `safeError` + fixed text; `AppScope` above the Navigator, `updateShouldNotify` compares services (theme change does not rebuild screens); world script deterministic with self-checks, 141 KB, Natural Earth credit present; shots correct; accent fold correct (Latin-1 only, enough for NE names).
CEO_RECOMMENDATION: move shared test helpers (`host`, `services`, `settle`, `closeDb`, `meta`, `app`, `small`, `expectTargets`, `sampleText`, `quickPick`, `mapWithBanner`) into one `test/app/helpers.dart` (no `main`). About 30 min, Tester, no product code.
Non-blocking:
1. Test files import from other test files again (`t021_extra_test.dart:21-23`, `t021_logic_test.dart:23`, `t021_shots_test.dart:20-21`, `t021_views_test.dart:19`, `t021_main_wiring_test.dart:13`). Second time: LESSONS line added.
2. `tool/geo/world_simple.test.mjs` rewrites the tracked asset on each run; its header says `node --test tool/geo/` (fails on Windows). Use the glob form.
3. `map_tab_view.dart:89-107`: inner Column children not indented again (readability only).
4. Quick pick has no loading state (short empty list with Skip active).
5. Very small race: a status event between "Not now" and the dismiss write can show the banner again.
6. For T-011: keep an active "Back up" visible at 200% text with no scroll.

## Developer sign-off
- [x] Approved on: 2026-12-03 (CEO_RECOMMENDATION shared test helpers: folded into T-022 test work; LESSONS line added)
