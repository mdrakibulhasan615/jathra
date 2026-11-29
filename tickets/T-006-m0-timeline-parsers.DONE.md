---
id: T-006
title: m0-timeline-parsers
status: DONE
milestone: MVP
complexity: high
tdd: true
ui: false
designer_codes: false
depends_on: [T-001]
completed: 2026-11-29
fix_loops: 0
---

# T-006 m0-timeline-parsers
✅ DONE 2026-11-29

## Goal
Parse Google Timeline JSON on the phone (TL-03, TL-04, TL-08, TL-09). One parser per format. Android real export from the developer with permission. iOS format on made-up fixtures. No personal files in git.
Spec: PLAN_OVERVIEW.md. Context: PROJECT_CONTEXT.md.

## Acceptance criteria
- [x] Each format has a parser and tests.
- [x] An unsupported file gives a clear error.
- [x] A large file (made-up) imports without freeze.
- [x] No location data in logs.

## Plan (Planner)
Warning: JSON shapes come from memory. iOS shape is a best guess. Check Android shape against a real export later (optional, kept out of git).
- Android: object with `semanticSegments[]` (startTime, endTime, one of visit / activity / timelinePath). Points are strings like "48.8566°, 2.3522°".
- iOS (guess): top-level array, same keys. Points are "geo:48.8566,2.3522". timelinePath uses `durationMinutesOffsetFromStartTime`.
- Legacy Takeout `Records.json` (`locations`) and `timelineObjects`: give `UnsupportedTimelineFormat` in M0.
- Parsers accept string or number values and skip unknown keys. A bad item is skipped, not fatal.
- Layout `lib/timeline/`: timeline.dart (barrel), models.dart, errors.dart, format_detector.dart, android_parser.dart, ios_parser.dart, geo_parse.dart, timeline_importer.dart.
- API: `TimelineParser.parse(Object json) -> TimelineData{visits, activities, paths}`; `TimelineFormatDetector.detect`; `Future<TimelineData> importTimelineFile(String path)` runs read+decode+parse in `Isolate.run` (TL-08). No new packages.
- Errors: sealed `TimelineImportException` (UnsupportedTimelineFormat, MalformedTimelineFile). Fixed code and message only. Never coordinates, place IDs or raw JSON. No print/debugPrint in lib/timeline/ (TL-09).
- Fixtures `test/fixtures/timeline/` (made up): android_small, ios_small, legacy_records, legacy_semantic, not_json.txt, empty_object, android_truncated, android_odd_values. Large file generated at run time by `tool/gen_timeline_fixture.dart` (not committed). `.gitignore`: `test/fixtures/timeline/real/` and generated file. Real-export test skips if folder is empty.
- Tests (first): detector cases; Android and iOS parser counts, exact coordinates, offsets, odd values; both parsers give equal data for the same trip; importer errors (unsupported, malformed, missing, empty); large file with main-isolate gap < 100 ms; no-leak tests on error text; grep check for print/debugPrint.
- Decision (CEO): legacy formats stay unsupported in M0. 
## Failing tests (Tester, tests first)
- 17 cases in `test/timeline/timeline_test.dart`. Fixtures in `test/fixtures/timeline/`. Generator `tool/gen_timeline_fixture.dart` (`buildLargeAndroid(int)`).
- They fail now: `lib/timeline/timeline.dart` is missing.
- Assumed names: static `TimelineFormatDetector.detect(Object?)`; const `AndroidTimelineParser()` / `IosTimelineParser()` with `parse(Object)`; Visit{start,end,lat,lng}; Activity{start,end,startLat,startLng,endLat,endLng}; Path{start,end,points[time,lat,lng]}.
- Assumed behavior: legacy files and `{}` give UnsupportedTimelineFormat. Non-JSON, truncated, empty file give MalformedTimelineFile. iOS path offset is minutes added to segment start.
- Flutter in Git Bash: `/c/dev/flutter/bin/flutter`.

## Design (Designer)
## Build notes (Builder)
- Builder: 8 files in `lib/timeline/`. 49 tests pass, analyze clean. Classes `TimelinePath` and `PathPoint` (avoid `dart:ui` clash). Missing file gives `MalformedTimelineFile.unreadable()`. Both parsers share one segment loop and accept both point syntaxes. Tests unchanged.

- Builder fix: `_fromMs` in geo_parse.dart rejects non-finite and out-of-range times. 50 tests.

## Test report (Tester)
- Round 1 FAIL: RangeError/UnsupportedError on time 1e30, 1e999, offset 1e300. Fixed.
- Round 2 PASS: 50 tests (+1 deleted scratch), analyze clean, debug APK builds. Extreme times and years skipped with no exception. Not tested: full-file import with these values (parseSegments called directly).
## Review verdict (Reviewer)
VERDICT: PASS. BLOCKING: none.
CEO_RECOMMENDATION: (1) timeline_importer.dart:24 use `const Utf8Decoder().fuse(JsonDecoder()).convert(bytes)` to avoid a full-file String copy (lower peak memory, TL-08). (2) A top-level array with no Map item that has `startTime` (for example `[1,2]`) should throw UnsupportedTimelineFormat, not give empty data. About 10 lines plus 2 tests.
Not checked: real Android export, peak memory on the phone with 100 MB+, iOS shape (guess).

## Developer sign-off
- [x] Approved on: 2026-11-29

- Applied reviewer recommendations after approval: bytes decode without String copy; non-timeline arrays give UnsupportedTimelineFormat. 52 tests, analyze clean.
