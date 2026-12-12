---
id: T-035
title: Mountains tab with ranked list and challenges
status: DONE
milestone: POST_MVP
complexity: normal
tdd: false
ui: true
review: false
designer_codes: true
external: []
depends_on: [T-033]
completed: 2026-12-06
fix_loops: 1
---
✅ DONE 2026-12-06

# T-035 Mountains tab with ranked list and challenges

## Goal
4-item glass pill (Map, Mountains, Stats, Settings). Mountains screen: Peaks | Challenges segments (MTN-01, MTN-03, MTN-04). Refs: wayfinder/mountains/proto/nav/option-c.png (frames 2-3), D-003, D-006, D-007 (.DONE.md). Proto errors to ignore: "in the world", volcano challenge.

## Acceptance criteria
- [x] Pill has 4 items; labels fit at 1.3x text scale.
- [x] Peaks: search, scope chips World (default) / Continent / Country, filters height + range, ranked rows (rank, name, region/range, height m, climbed tick). Text "of N peaks in Jathra", never "world".
- [x] Rank info button explains the checked-list rule.
- [x] Empty search shows "Request this peak" entry (wired in T-038; stub disabled until then).
- [x] Challenges: 4 lists, count + ring + ticked list.
- [x] Row tap opens mountain page route (T-036; placeholder until then).
- [x] Smooth scroll on 3.4k rows; glass gotchas respected.

## Plan (Planner if high, else CEO)
- shell: lib/app/shell.dart + lib/design/components/bottom_pill.dart -> 4 tabs (Map, Mountains, Stats, Settings); labels fit 1.3x text scale.
- new lib/app/mountains/: mountains_tab.dart (Peaks | Challenges segments), peaks list, challenges view. Reuse glass components (pill_chip, glass_card, showGlassSheet).
- data: use PeaksRepository (rankedPeaks(scope, minHeight,maxHeight,range), searchByName, challengeProgress(id)). Add small repo methods only if needed: climbedPeakIds(), peaksByIds(ids), list of continents/countries/ranges for chips/filters. Keep in lib/data/peaks_repository.dart + test.
- rank text: "#N of M peaks in Jathra"; never "world". Rank info sheet: checked-list rule (D-003).
- empty search: disabled "Request this peak" row (T-038 wires it).
- row tap: push placeholder route `MountainPage(peakId)` stub (T-036 replaces).
- perf: ListView.builder with itemExtent, no per-row RepaintBoundary behind Glass, ClampingScrollPhysics, overscroll off.
- tests: widget tests for pill (4 items, 1.3x), peaks list (scope chips, search empty -> request row), challenges (count + ticked); repo tests for any new methods.
- refs: wayfinder/mountains/proto/nav/option-c.png frames 2-3; D-003, D-006, D-007; wayfinder/glass-redesign/SPEC.md.
## Design (Designer)
- files: lib/design/components/bottom_pill.dart (4 tabs, FittedBox labels, max 96dp), lib/app/shell.dart (required mountainsTab; IndexedStack [mountains, stats, settings]), lib/design/components/app_scaffold.dart (scroll flag), lib/design/tokens/glass_tokens.dart (Ph.funnelSimple), new lib/app/mountains/mountains_tab_view.dart, new lib/app/mountains/mountain_page.dart (placeholder MountainPage.route(id, name:)), new test/app/t035_shots_test.dart.
- MountainsTabView inputs: loadScope, countriesOf, countryNames, climbed, challenges, onOpenPeak, onRequestPeak; exports ChallengeItem, challengeText, fmtInt.
- builder needs repo: climbedPeakIds() -> Set<String>; peakCountries() -> Map<String,List<String>> (peak_ranks 'country:%'); challengePeakIds(id) -> List<String> (seven = union); peaksByIds(ids) -> List<Peak>.
- builder also: AppServices.peaks; MountainsTab wrapper (reload climbed on show); lib/main.dart:111 pass mountainsTab (app does not compile now); fix Shell initialIndex in t011/t023/t025/t028/glass_route tests (stats=2, settings=3).
- note: search filters current scope list; continent list hard-coded (shortcut comment). Not checked: open sheets, device.
## Build notes (Builder)
- repo: climbedPeakIds, peakCountries, challengePeakIds (dedup; seven = union), peaksByIds (input order); _challenge(id) helper shared with challengeProgress. 4 repo tests.
- AppServices.peaks (optional, default DriftPeaksRepository(db)). new lib/app/mountains/mountains_tab.dart (reload on show + after mountain page closes; double-tap guard; onRequestPeak null). lib/main.dart passes MountainsTab.
- tests: Shell indexes shifted in 10 test files; glass_components_test wrap() sets screen width 360; new test/app/t035_mountains_tab_test.dart.
- Seven Summits blurb: "Two lists exist (Bass, Messner); the one with more climbs counts".
- open: challenge load error only logged -> stuck on "Loading challenges…".
- analyze clean; flutter test 630 pass / 60 skip / 0 fail.
## Test report (Tester)
- run 1: FAIL. analyze PASS; flutter test 630/60skip/0fail; supabase tests 140/140. Device SM-S918B debug APK (build-number 2001; phone had versionCode 2001).
- PASS: 4-item pill at 1.0 + 1.3x; peaks chips/filters/"Rank of 3,324 peaks in Jathra"; rank info sheet; empty search + disabled request row; challenges 4 cards + sheets; row tap -> placeholder; scroll 103 frames, 0 dropped (60 Hz, debug).
- FAIL: lib/app/mountains/mountains_tab.dart:77-78 catch only debugPrint -> _challenges null -> mountains_tab_view.dart:392 "Loading challenges…" forever. Also _open (~82-93) no catch for peaksByIds.
- not tested: ticked rows on device (no climbs), release perf.
- loop 1: builder -> error state + retry for challenges; catch in _open.
- dev check-in 1 (developer): 1 px overflow warnings in some places; Continent/Country scope rank >99 truncates (100 shows "10"). -> designer.
- dev add: typed min/max height fields; limits = lowest / highest peak height in current scope list. -> same designer pass.
- designer pass: overflow not reproduced (new test/app/t035_overflow_test.dart, 360/412dp x 1.0/1.3, 0 overflows; device logcat clean); likely the cut rank. Sheets lost ~38dp top gap (ListView padding zero). Rank width now measured with TextPainter (tests 100, 1,299, 120). Typed min/max fields (hints from scope list, reject out of range, min>max error; heightInput()). Gate after: analyze clean, flutter test 637/60skip/0fail.
- dev add 2: Country sheet search bar + multi-country select; multi = merged list re-ranked with D-003 order/ties (CEO default). -> designer.
- designer pass 2: country sheet search (case/accent fold), multi-tick + Clear/Done, chip "Albania +2"/"4 countries"; mergeRanks() in view (height, prominence, name; ties share rank, skip). Tests t035_country_test.dart + overflow extended. 640 pass. Limit: accent fold Latin only.
- dev: search "m" showed Armenia (substring). CEO small fix: nameMatches() word-start match for country + peak search; test added. flutter test -j 2: 641 pass (full -j default: 2 timing tests flaky under load: places_repository perf, t028). APK on phone.
- dev: "m" first result Isle of Man. CEO fix: searchByName() in country sheet = name-start matches first, then word-start, A-Z kept; test added. Peak search keeps rank order. 642 pass (-j 2).
- dev: wants whole-name prefix only ("o" gave Cho Oyu). nameMatches = foldName(name).startsWith(q), country + peak search; searchByName removed. 641 pass. APK on phone.
- data: World lowest = "Corno di Nibbio" 2 m (ITA, not a high point) -> bad row, fix in tool/geo/peaks_fixes.json (follow-up).
- run 2: PASS. analyze clean; flutter test 631/60skip/0fail; supabase 140/140. Error "Challenges did not load." + Try again (view:402); failed refresh keeps last list (tab:86); _open finally resets guard. Untested: keep-last-list path, _open throw.

## Developer sign-off
- [x] Approved on: 2026-12-06
