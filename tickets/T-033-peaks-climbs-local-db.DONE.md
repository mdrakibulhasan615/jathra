---
id: T-033
title: Peaks, climbs and wishlist in the local database
status: DONE
milestone: POST_MVP
complexity: normal
tdd: true
ui: false
review: true
designer_codes: false
external: []
depends_on: [T-032]
completed: 2026-12-05
fix_loops: 0
---
✅ DONE 2026-12-05

# T-033 Peaks, climbs and wishlist in the local database

## Goal
drift tables + repository for peaks (loaded from bundled asset, versioned like Countries), climbs and wishlist (MTN-02). Decisions: wayfinder/mountains/D-004, D-005 (.DONE.md).

## Acceptance criteria
- [x] Peaks table loaded from assets/geo/peaks.v1.json; reload on new data version without touching user rows.
- [x] Climbs: id, peakId, year (required), month?, day?, route?, partners?, notes? (<= 2000), dirty flag + soft delete (T-011 pattern).
- [x] Wishlist: per peak, dirty + soft delete. First climb clears wishlist for that peak.
- [x] Queries: ranked list by scope (World/Continent/Country) + filters (height, range), search by name, climbs per peak newest first, challenge progress (count + ticked list; Seven Summits complete at 7 of one version).
- [x] Guest use works (no sign-in).
- [x] drift schema migration + `drift_schemas/` committed; codegen committed.

## Plan (Planner if high, else CEO)
- files: lib/data/db/tables.dart (Peaks, PeakRanks?, Climbs, Wishlist), app_db.dart (schemaVersion 2 + onUpgrade v1->v2), new lib/data/peaks_ref.dart (asset loader, pattern countries_ref.dart), new lib/data/peaks_repository.dart (+ drift impl like drift_places_repository.dart), drift_schemas/drift_schema_v2.json, test/data/generated schema_v2.
- asset: assets/geo/peaks.v1.json {version, challenges{8000,hp{ISO3:id},seven{bass,messner},my10}, peaks[{id,name,height,prominence,lat,lon,countries[],continents[],range,rank{world,continent{},country{}},challenges[],highPointOf[]}]}. Ranks precomputed (D-003); app never computes ranks.
- load: Meta key 'peaks_version'; asset version > stored -> upsert peaks (+ rank rows) in one transaction, never delete peak ids, never touch climbs/wishlist.
- climbs: id (uuid text), peakId, year req, month?, day?, route?, partners?, notes? (<=2000, enforce in repo), createdAt/updatedAt/deletedAt/dirty (T-011 pattern). Wishlist: peakId PK + same sync columns. addClimb clears wishlist (soft delete + dirty) in same transaction.
- queries: rankedPeaks(scope World|Continent(name)|Country(iso3), minHeight?, maxHeight?, range?) ordered by scope rank then prominence desc then name; searchByName; climbsFor(peakId) newest first (year,month,day desc, nulls last); challengeProgress(id) -> count + ticked ids; seven complete when all 7 of bass or messner climbed. Soft-deleted rows excluded everywhere.
- acceptance: all ticket criteria; migration test v1->v2 keeps places data; guest (no sign-in) path works.
## Build notes (Builder)
- tables.dart: Peaks (id,name,height,prominence?,lat,lon,range?), PeakRanks (PK peakId+scope; scope 'world'|'continent:<name>'|'country:<ISO3>'), Climbs, Wishlist (WishlistEntry). UtcMs times, dirty + deletedAt (T-011 pattern).
- app_db.dart: schemaVersion 2; onUpgrade from<2 createTable x4; meta schema_version written on create/upgrade.
- peaks_ref.dart: PeaksRef.load parses whole asset first (wrong shape -> FormatException, nothing written); skip if version <= Meta 'peaks_version'; one transaction: delete rank rows of asset peaks, upsert peaks, insert ranks, store version. Peaks never deleted.
- challenge storage: asset `challenges` JSON kept as-is in Meta 'peaks_challenges' (replaced on reload). List -> simple; map of strings -> hp (counts countries); map of lists -> versions (seven: done/total = best version, ticked = union).
- peaks_repository.dart: PeakScope/RankedPeak/ChallengeProgress/PeaksRepository/DriftPeaksRepository per test header. Writes bump updatedAt past old row (_after, like places). addClimb clears wishlist only when no live climb existed. searchByName: instr(lower(name), lower(q)) (ASCII fold only). wishlist() ordered by createdAt.
- data.dart exports both. pubspec asset already listed.
- startup: lib/app/bootstrap.dart soft-loads peaks after countries (new param loadPeaksJson; failure -> debugPrint safeError, app continues). Shortcut: decodes ~1 MB asset each start to read version.
- codegen: build_runner build; drift_dev schema dump -> drift_schemas/drift_schema_v2.json; schema generate -> test/data/generated/schema_v2.dart + schema.dart.
- checks: flutter analyze clean; flutter test all pass (602, 57 skipped). Tests unchanged.
## Test report (Tester)
- TDD red 2026-12-05: test/data/peaks_repository_test.dart (25 tests, API contract in header), test/data/peaks_helpers.dart (fixtures), test/data/migration_test.dart (v2 + v1->v2 keeps places/area_marks/meta). Compile fails: no db.peaks/climbs/wishlist, PeaksRef, DriftPeaksRepository, PeakScope.
- semantics (CEO OK): addClimb ArgumentError on unknown peak, year <1900 or >now+1, month !1..12, day !1..31, day without month, notes >2000. Sort rank asc, prominence desc nulls last, name. Height bounds inclusive. hp counts countries (197). seven done = max(bass, messner).
- CEO decisions: reload replaces rank/challenge rows of every peak in the asset (asset never drops ids, D-004). Wishlist add allowed after a climb (only first climb clears it).
- Test after build 2026-12-05: PASS. analyze clean; flutter test 605 pass/57 skip; supabase/tests 119 pass; apk --debug built; apk --release split arm64 built.
- Added test/data/t033_bootstrap_test.dart: guest bootstrap (account null) loads 3324 peaks, climb+wishlist survive restart on file DB; bad peaks asset does not block start; timing.
- Criteria: peaks load + higher-version reload keeps climbs/wishlist PASS; climbs fields/validation/soft delete PASS; wishlist + first climb clears PASS; queries/challenges (seven 7-of-one) PASS; guest PASS; v1->v2 migration + schema_v2 dump PASS.
- Timing (host JIT, memory DB): PeaksRef.load first load 112 ms; same-version start 17 ms (decode ~1 MB asset only). Device not measured.
- Device R5CW22W65RF (unlocked, no unlock done): debug APK install refused (versionCode 1 < installed 2001, release split). Installed release arm64 over it (install -r, data kept, real v1->v2): cold start 230 ms to activity, no crash/FATAL, no "Peaks not loaded". Stats: Countries 5 of 197; marks shown (TR, SA; TH, MY before). Before-upgrade count not captured (release not debuggable).
## Review verdict (Reviewer)
<!-- VERDICT: PASS | NEEDS_FIXES -->
- VERDICT: PASS 2026-12-05. Blocking: none. CEO_RECOMMENDATION: none.
- migration: onUpgrade only creates 4 tables (IF NOT EXISTS, rerunnable); migrateAndValidate v1->v2 keeps rows; device upgrade OK.
- reload: parse before write; upsert, no deletes; rank rows replaced in one txn; user rows untouched.
- sync cols match T-011 (UtcMs, dirty default true, _after(), soft delete, uuid v4 climb id, wishlist PK peakId).
- minor: Feb 31 accepted; rank delete isIn ~3.3k vars (ok on bundled sqlite 32766 limit).
- T-034 notes: max lengths for route/partners (repo + server CHECK); notes length = UTF-16 units, server must match.

## Developer sign-off
- [x] Approved on: 2026-12-05 (developer)
