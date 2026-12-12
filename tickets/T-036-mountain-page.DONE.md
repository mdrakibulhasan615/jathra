---
id: T-036
title: Mountain page and log a climb
status: DONE
milestone: POST_MVP
complexity: normal
tdd: true
ui: true
review: false
designer_codes: true
external: []
depends_on: [T-033, T-035]
completed: 2026-12-06
fix_loops: 0
---
✅ DONE 2026-12-06

# T-036 Mountain page and log a climb

## Goal
Mountain page + Log a climb sheet (MTN-02, MTN-03, MTN-06). Ref: wayfinder/mountains/proto/page/page.png, proto/ref-mountain-page.png; decisions D-005, D-011 (.DONE.md). Real glass (SPEC D20), not the proto CSS.

## Acceptance criteria
- [x] Order: hero slot (placeholder glass area until T-041; newest climb photo if any), name + region/range, height numerals (whole m), rank tiles (country rank per country; Jathra rank + info), challenge chips, your climbs (newest first), photos row slot (T-037), "Report an error" link (T-038).
- [x] Climb card: Climbed tick, partial date shows only given parts, route, partners, notes preview, Self-reported chip, menu Edit / Delete (warn if photos).
- [x] Log a climb sheet: year required, month/day optional, route, partners, notes (<= 2000, counter). After save: "Mark <country> as Been?" in same sheet only if not Been/Lived; border peak asks which country. Never auto-marks.
- [x] Wishlist toggle when not climbed; after first climb Wishlist hidden, one full-width "Log another climb".
- [x] Action buttons fixed at bottom over fade.
- [x] Unit tests: partial date format, wishlist clear on first climb, country offer rule.

## Plan (Planner if high, else CEO)
- files: lib/app/mountains/mountain_page.dart (replace placeholder; keep `MountainPage.route(peakId, name:)` signature), new lib/app/mountains/climb_sheet.dart (Log/Edit climb sheet via showGlassSheet), lib/app/mountains/climb_format.dart (pure helpers).
- repo: add `updateClimb(id, {year, month, day, route, partners, notes})` to PeaksRepository + Drift impl (same validation as addClimb, dirty=true, updatedAt via _after); update test fakes.
- page data: peaksByIds([id]), rankedPeaks for country/Jathra rank, peakCountries, climbsFor, isWishlisted, challenge ids containing peak; country Been/Lived from places repo.
- pure helpers (unit-tested): `formatPartialDate(y,m,d)`, `countryOfferTargets(peakCountries, statusById)` -> countries not Been/Lived (empty = no offer; >1 = ask which).
- slots: hero placeholder glass (T-041), photos row slot (T-037, hidden/empty), "Report an error" link no-op or snackbar (T-038). Delete warns on photos: photo count = 0 until T-037 (param hook).
- tests: test/app/t036_*_test.dart: partial date, wishlist cleared on first climb (repo), offer rule, page widget order + Log another climb, sheet year required + notes counter.
## Design (Designer)
- new: lib/app/mountains/mountain_page_view.dart, climb_sheet.dart, climb_format.dart (formatPartialDate, daysInMonth, countryOfferTargets(peakCountries, Map<String,PlaceStatus>) implemented); test/app/t036_shots_test.dart (SHOTS=true).
- changed: mountains_tab_view.dart (`showRankInfo(context)` now top-level); glass_tokens.dart Ph.dotsThree/flag/trophy/caretDown/pencilSimple.
- mountain_page.dart untouched: builder swaps placeholder for MountainPageView, keeps route().
- VM: MountainPageData{peak, countries List<({id,name,int? rank})>, jathraRank?, jathraTotal, challenges ids, climbs newest first, wishlisted, photoCounts Map<climbId,int>, offer List<(id,name)>}.
- View: MountainPageView(data?, name?, onRetry?, onToggleWishlist, onSaveClimb(ClimbInput, Climb? editing) Future, onDeleteClimb(Climb) Future, onMarkBeen(countryId)? Future, onReportError?, hero?, photos?). data null = loading; onRetry = error state. Save throw -> inline error, sheet stays open.
- ClimbInput record {year, month?, day?, route?, partners?, notes?}; blank -> null. Limits from DriftPeaksRepository.max*.
- open: Edit never offers Been (only new climb); challenge chips read-only; offer step keeps title "Log a climb"; bottom bar padding fixed 52dp (no large-text adapt).
- unchecked: Day-field cut-off fix not re-shot; 1.3x text, phone, TalkBack.
## Build notes (Builder)
- tdd failing list: test/app/t036_wiring_test.dart (4, placeholder page); test/data/t036_update_climb_test.dart (no updateClimb). Passing: t036_logic_test (12), t036_views_test (9).
- updateClimb contract (test header): (id, {required year, month, day, route, partners, notes}) -> Future<void>; replace all fields (null clears), validate like addClimb, dirty, updatedAt > old, keep id/peakId/createdAt; unknown/deleted -> ArgumentError, no write; never touch wishlist.
- built: peaks_repository.dart updateClimb + shared _checkClimb; mountain_page.dart stateful loader -> MountainPageView, route() kept, reload after save/delete/wishlist/markBeen. analyze clean; 63 tests pass (t036_*, peaks_repository, t035_mountains_tab).
- open: delete/wishlist errors only safeError-logged; reload fail keeps last data; Jathra rank reads full world list per load (perf unmeasured); not on device.
- wiring: AppServices via AppScope, names via countryNames; reload after save; offer -> repo.setStatus(id, PlaceStatus.been).
## Test report (Tester)
- PASS. analyze clean; flutter test 682 pass/63 skip/0 fail; supabase 140/140.
- fixed stale t035_overflow_test (real page needs AppScope). Added t036_overflow (360/412dp, 1.3x), t036_delete, t036_rank_bench.
- rank: rankedPeaks(world) 3324 rows: 51 ms first, 16.5 ms avg (host).
- device S23: page + log sheet OK, cancelled (no data written), no logcat errors. Not on device: save, Been offer, edit/delete, Log another. Covered by widget tests.
- gaps: hero photo/photos row/Report error = T-037/T-038 slots. No TalkBack, no release APK.

## Developer sign-off
- [x] Approved on: 2026-12-06
