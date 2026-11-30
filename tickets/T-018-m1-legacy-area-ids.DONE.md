---
id: T-018
title: m1-legacy-area-ids
status: DONE
milestone: MVP
complexity: normal
tdd: true
ui: false
designer_codes: false
depends_on: [T-004]
completed: 2026-11-30
fix_loops: 1
---

# T-018 m1-legacy-area-ids
✅ DONE 2026-11-30

## Goal
Origin: Reviewer recommendation on T-004 Part A, chosen by the developer on 2026-11-30 ("new ticket").
Make `tool/geo/fetch_adm2.mjs` compare each new import with the last asset. Match areas by name plus nearest centroid. Write the old-to-new ID pairs into `legacy_ids` automatically.
Reason: area IDs are a hash of name + rounded centroid (about 100 m). Almost any upstream boundary edit changes the hash. A manual `legacy_ids` map is easy to forget, so user marks (CITY-08) would be lost on a data update.
Effort estimate: about 40 lines plus 1 test. Run it before the first public data update, and before M1 stores area marks (T-009 and T-011).

## Acceptance criteria
- [x] A new import compares with the previous asset in `assets/geo/` and writes `legacy_ids` (old ID to new ID).
- [x] Ambiguous matches (two candidates, no match, a split or a merge) are listed in `SOURCES.json` notes, not guessed.
- [x] `AreaSet.resolve(oldId)` returns the new area (existing behaviour, test with the generated map).
- [x] A test with two small fixture versions (moved centroid, renamed area, removed area, new area).

## Plan (CEO, 2026-11-30; planner skipped: goal is clear; no phone needed)
- New `tool/geo/legacy_ids.mjs` (node, no new package): `matchAreas(oldAreas, newAreas, opts)` where an area is `{id, name, centroid:[lon,lat]}` (centroid of the stored shape; both assets are made the same way). Rules: pair by equal name and nearest centroid within a limit (default 0.05 deg); duplicate names are paired one-to-one by distance (closest pairs first); a pair is ambiguous when the second-best candidate is within 1.25x of the best distance: list it, do not guess. Unmatched old areas (removed, merged, split) and unmatched new areas are listed. Result `{legacy: {oldId: newId} (only where the id changed), unmatchedOld, unmatchedNew, ambiguous}`. Pure function, deterministic (sort ids).
- Integrate in the asset scripts (`tool/geo/clip_adm2.mjs` and the Brunei generator, whichever writes `MYS_adm2.v*` and `BRN_vor.v*`): read the previous asset of the same country (gunzip + JSON, same layout `decodeAreas` reads), compute `matchAreas`, write `legacy_ids` into the new asset (the codec and `AreaSet.legacyIds` already support it) and the lists into `SOURCES.json` notes (`legacyIdReport`: counts and the unmatched and ambiguous ids). With no previous asset: no `legacy_ids`, no error. The current assets (v20261130) stay byte-identical when old and new are the same (empty `legacy_ids`).
- Chains: if an old asset already has `legacy_ids`, carry them forward (old-old to new): resolve by composing maps.
- Tests (tdd): `tool/geo/legacy_ids.test.mjs` (run with `node --test`): moved centroid (same name, small move) pairs; renamed area (same place, new name) is listed as unmatched old + unmatched new (not guessed); removed area; new area; duplicate names (two "Kota" areas) paired by distance; ambiguous case listed; empty old; empty new; chain composition; determinism (shuffled input gives the same result). Dart test `test/geo/legacy_ids_test.dart`: build an `AreaSet` with `legacyIds` through `encodeAreas`/`decodeAreas` and check `resolve(oldId)` returns the new area and an unknown id returns null; and the committed assets decode with an empty or absent `legacyIds`.
- Limit (comment in code): matching by name + centroid cannot follow a split or a merge; those go to the report for a human decision (CITY-08).

## Plan (Planner)
## Failing tests (Tester, tests first, 2026-11-30)
- `tool/geo/legacy_ids.test.mjs` (13 tests; fails: `ERR_MODULE_NOT_FOUND tool/geo/legacy_ids.mjs`). `test/geo/legacy_ids_test.dart` (3 tests; passes now because the codec and `resolve` already exist; both committed assets decode with empty `legacyIds`).
- Assumed: `matchAreas(oldAreas, newAreas, {maxDistDeg = 0.05}) -> {legacy, unmatchedOld, unmatchedNew, ambiguous}`; area `{id, name, centroid:[lon,lat]}`; `legacy` `{oldId: newId}` only where the id changed; `unmatchedOld`, `unmatchedNew`, `ambiguous` sorted id arrays; `ambiguous` holds old ids that are not in `legacy` and not in `unmatchedOld` (test ratio about 1.15 is ambiguous; ratio 4 is not). `composeLegacy(oldMap, newMap) -> {oldOldId: newId}`: an `oldMap` value that is a key of `newMap` is retargeted; other `oldMap` entries stay; all `newMap` entries are added; identity pairs are dropped.
- Not tested: integration into `clip_adm2.mjs` and the Brunei generator, and the `SOURCES.json` `legacyIdReport` (no testable shape yet; Builder adds a test for the integration helper).

## Design (Designer)
## Build notes (Builder)
## Build notes (Builder, 2026-11-30)
- New: `tool/geo/legacy_ids.mjs` (`matchAreas`, `composeLegacy`; split/merge limit in a comment), `tool/geo/legacy_report.mjs` (`previousAssetAreas(dir, prefix, excludeFile)`, `buildLegacy(prevAreas, prevLegacy, newAreas)`; report has `paired`, `unmatchedOld`, `unmatchedNew`, `ambiguous`; centroid = area-weighted centroid of the largest outer ring, the same rule as the area id), `tool/geo/add_legacy_ids.mjs` (post-step `<asset>`: finds the previous asset itself, writes `legacy_ids` and re-gzips only when the map is not empty, writes `legacyIdReport` to SOURCES.json), `tool/geo/legacy_report.test.mjs` (3 tests). Edited `fetch_adm2.mjs` (sets `legacy_ids` from `buildLegacy`, adds `legacyIdReport`; no previous asset: `legacy_ids` stays `{}`) and `gen_brn_voronoi.dart` (runs the node post-step before it deletes the old asset; keeps `legacyIdReport` in SOURCES.json).
- Results: node 18/18 (13 original + 3 new + 2 overlap), `flutter test` 200/200, analyze clean. Re-ran `dart run tool/geo/gen_brn_voronoi.dart` twice (SOURCES.json backup restored each time): sha256 unchanged (BRN_vor `a2eeb634...`, MYS_adm2 `ef809f37...`). `add_legacy_ids.mjs` in a temp dir with an identical previous asset: 0 legacy ids, byte-identical asset.
- Deviations: `clip_adm2.mjs` unchanged (it never changes ids: it dies if an id is not in the previous asset and already carries `legacy_ids` forward; ids change only in `fetch_adm2.mjs`, so the matcher is wired there). `add_legacy_ids.mjs` takes only `<asset>`. An empty map is written as `legacy_ids: {}` (the Dart codec requires the key; keeps the assets byte-identical). Ambiguous old ids are not in `unmatchedOld`; the new candidates of an ambiguous pair go to `unmatchedNew` (my choice: the tests do not set it).
- Open: `node --test tool/geo/` (directory form) fails on this node version; use `node --test tool/geo/*.test.mjs`. `fetch_adm2.mjs` was not run end to end (needs the network); covered only by helper tests. New `.mjs` files use LF.

## Test report (Tester, 2026-11-30, no phone)
Round 1 PASS with 2 minor defects. flutter test 200/200, analyze clean, `node --test tool/geo/*.test.mjs` 18/18. Committed assets unchanged: sha256 MYS_adm2.v20261130 `ef809f37...a5cd`, BRN_vor.v20261130 `a2eeb634...0e3` (match SOURCES.json); `git status` in assets/geo shows only SOURCES.json changed (by this ticket).
- Edge cases (fake data from the MYS asset, 159 areas): (a) second release (+0.003 deg, 2 renamed, 3 deleted, 3 new): 154 mapped, 0 wrong pairs, 5 unmatched old and 5 unmatched new with the right names, 0 ambiguous; (b) all moved 0.0006: 145 ids changed, 145 mapped one-to-one, 0 duplicate targets (also with duplicate names); (c) chain over 3 releases: 50 of 50 release-1 ids resolve in release 3 (checked with Dart `decodeAreas` and `AreaSet.resolve`); (d) previous asset missing: clean no-op, exit 0; previous or new asset corrupt: raw Node stack trace (no clear message), asset NOT changed; (e) post-step twice: byte-identical; (f) no self-map; no duplicate targets in single-step output.
- Defect 1 (Builder, minor): in a chain with a deletion, `composeLegacy`/`buildLegacy` keeps entries whose target no longer exists in the new asset (2 dead keys; `resolve` returns null, no crash). Fix: in `buildLegacy` drop entries whose target is not in `newAreas`.
- Defect 2 (Builder, minor): `add_legacy_ids.mjs` calls `recordSource`, which writes the repo `assets/geo/SOURCES.json` even when the asset is in another folder (the tester's temp runs added entries; restored from backup). Fix: derive the SOURCES.json path from the asset folder, or make it an option.
- Also: corrupt gz gives a raw stack trace (add a clear message). No network use. Not tested: `fetch_adm2.mjs` end to end; `gen_brn_voronoi.dart` second run (Builder ran it twice, hashes unchanged); real upstream data; the 0.05 deg limit is untuned.
## Fix round (Builder, checked by the CEO, 2026-11-30)
The Builder's own report on this round was not delivered; the CEO checked the code and ran the checks. Done: `buildLegacy` now drops entries whose target is not in the new areas (`legacy_report.mjs` line 40); `add_legacy_ids.mjs` writes the SOURCES.json next to the asset (line 21: never the repo file); a corrupt gzip gives one clear message "`<file>`: not a valid gzip asset" (`legacy_report.mjs` line 23). Re-run by the CEO: node tests 21/21 (3 new), flutter test 200/200, analyze clean; asset hashes unchanged (BRN_vor `A2EEB634`, MYS_adm2 `EF809F37`).

## Fix round 2 (Builder, checked by the CEO, 2026-11-30)
The Builder's report was again not delivered (it stopped with background work running); the CEO verified. Merge case: the reviewer probe (o1 d=0.001, o2 d=0.0011, same name, one new area) now gives `{"legacy":{},"unmatchedOld":[],"unmatchedNew":["n"],"ambiguous":["o1","o2"]}`. Rerun case: `previousFor` in `legacy_report.mjs` (line 41) uses the same-name asset as the previous one before a write (`add_legacy_ids.mjs` takes a copy of the same-name asset taken before the rewrite; test at `legacy_report.test.mjs` line 79). CEO re-run: node tests 24/24 (3 files), flutter test 200/200, analyze clean, asset hashes unchanged (BRN_vor `A2EEB634`, MYS_adm2 `EF809F37`).

## Review verdict (Reviewer)
Round 1: VERDICT: NEEDS_FIXES (fix_loops 1).
BLOCKING (both Builder): (1) `tool/geo/legacy_ids.mjs:33`: the matcher guesses on a merge. It marks only the best old id of an ambiguous new candidate list; the second, farther old id then pairs with that new area. Probe: o1 at d=0.001 and o2 at d=0.0011, same name, one new area: result `legacy {o2:n}`, `ambiguous [o1]` (breaks acceptance criterion 2). Fix: mark all old ids in that list within 1.25x as ambiguous, or block that new id from pairing; add the case to `legacy_ids.test.mjs`. (2) `tool/geo/fetch_adm2.mjs:114` and `tool/geo/gen_brn_voronoi.dart:100-104`: a rerun with the same version excludes the existing file, finds "no previous asset" and overwrites it, deleting its `legacy_ids` chain; in the Dart script `_version` is a fixed constant bumped by hand, so if the sites change and nobody bumps it, ids change with no match and no error and user marks are lost (CITY-08). Fix: when the output name already exists, use that file as the previous asset (read it before writing), or stop with a clear error; add a test.
Not blocking: run order is safe (a failing post-step throws before the old asset is deleted or SOURCES.json written; a rerun repairs it); `legacy_ids: {}` for an empty map is correct; ambiguous ids left out of `unmatchedOld` accepted; the `buildLegacy` fixes are correct; no network, no secrets, no dead code. Evidence: node 19/19 on the two test files (the CEO count 21 included the 2 overlap tests); `flutter test test/geo/legacy_ids_test.dart` 3/3.
Not checked by the reviewer: full flutter suite, `fetch_adm2.mjs` end to end, env.local.json.
<!-- VERDICT: PASS | NEEDS_FIXES -->
<!-- BLOCKING: ... -->
<!-- CEO_RECOMMENDATION (optional): ... -->

Round 2: VERDICT: PASS. BLOCKING: none.
Both round 1 blocking items are fixed: merge case (`legacy_ids.mjs:33` marks all old ids within 1.25x ambiguous; test `legacy_ids.test.mjs:114`); rerun case (`previousFor` at `legacy_report.mjs:42` uses the same-name asset as previous; `fetch_adm2.mjs:114` calls it before the write; `gen_brn_voronoi.dart:102` copies the asset to `.prev` before the overwrite on line 103; if the sites change and the version stays the same, ids are matched against the copy, the chain is composed and written; tests at `legacy_report.test.mjs:79` and the one after). Checks: node 24/24 (3 files), flutter test 200/200, analyze clean, asset sha256 unchanged (BRN_vor `a2eeb634`, MYS_adm2 `ef809f37`). The `.prev` file never goes into the app bundle (pubspec lists the asset files by name).
CEO_RECOMMENDATION: in `tool/geo/gen_brn_voronoi.dart:111` delete `.prev` only after the exit-code check succeeds (today a failed node step deletes the only copy of the old chain; it could then be recovered only from git). About 1 line moved.
Not checked: `fetch_adm2.mjs` end to end (needs the network); the matcher on real upstream data.

## Developer sign-off
- [x] Approved on: 2026-11-30 (reviewer's last recommendation applied by the CEO after approval: `.prev` is deleted only after the legacy-ID step succeeds in `gen_brn_voronoi.dart`; gate re-run: analyze clean, 200 Dart tests, node 24/24, asset hashes unchanged, no `.prev` left)
