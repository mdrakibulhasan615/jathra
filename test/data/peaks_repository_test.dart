// T-033 tests (written first). API contract for the Builder (all exported from package:summit_tracker/data/data.dart):
//  tables.dart: Peaks (row class Peak {String id, name; int height; int? prominence; double lat, lon; String? range; ...}),
//   Climbs (row Climb {String id (uuid), peakId; int year; int? month, day; String? route, partners, notes;
//   DateTime createdAt, updatedAt; DateTime? deletedAt; bool dirty}),
//   Wishlist (@DataClassName('WishlistEntry'), PK peakId; DateTime createdAt, updatedAt; DateTime? deletedAt; bool dirty).
//   Rank + challenge storage: Builder's choice. AppDb getters: db.peaks, db.climbs, db.wishlist. schemaVersion 2.
//  lib/data/peaks_ref.dart: class PeaksRef { static Future<bool> load(AppDb db, {required String assetJson}); }
//   true = loaded. Loads only when asset version > Meta 'peaks_version' (then stores it). Upserts, never deletes peaks,
//   never touches climbs/wishlist. One transaction.
//  lib/data/peaks_repository.dart:
//   class PeakScope { const PeakScope.world(); const PeakScope.continent(String name); const PeakScope.country(String iso3); }
//   class RankedPeak { final Peak peak; final int rank; }
//   class ChallengeProgress { final int done; final int total; final List<String> ticked; final bool complete; }
//    ticked = climbed peak ids in the challenge. hp: total/done count countries (one peak can count for 2).
//    seven: total 7, done = max(bass, messner), complete when all 7 of one version climbed.
//   abstract class PeaksRepository + class DriftPeaksRepository(AppDb db, {DateTime Function()? now}):
//    Future<List<RankedPeak>> rankedPeaks(PeakScope scope, {int? minHeight, int? maxHeight, String? range})
//     order: scope rank asc, prominence desc (null last), name asc. Height bounds inclusive. Peaks without scope rank excluded.
//    Future<List<Peak>> searchByName(String query)  case-insensitive substring, height desc.
//    Future<Climb> addClimb(String peakId, {required int year, int? month, int? day, String? route, String? partners, String? notes})
//     ArgumentError: unknown peak, year < 1900 or > now.year + 1, month not 1..12, day not 1..31, day without month,
//     notes > 2000 chars. Soft-deletes + dirties the wishlist row of that peak in the same transaction.
//    Future<void> deleteClimb(String id)  soft delete (deletedAt set, dirty true, updatedAt bumped).
//    Future<List<Climb>> climbsFor(String peakId)  live only; year, month, day desc, nulls last.
//    Future<void> addToWishlist(String peakId); Future<void> removeFromWishlist(String peakId) (soft delete + dirty)
//    Future<bool> isWishlisted(String peakId); Future<List<String>> wishlist()  live peak ids.
//    Future<ChallengeProgress> challengeProgress(String id)  ids: '8000', 'hp', 'seven', 'my10'; unknown -> ArgumentError.
import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:summit_tracker/data/data.dart';

import 'data_helpers.dart';
import 'peaks_helpers.dart';

void main() {
  late AppDb db;
  late DriftPeaksRepository repo;

  setUp(() async {
    db = AppDb.memory();
    await PeaksRef.load(db, assetJson: peaksFixtureV1());
    repo = DriftPeaksRepository(db, now: fakeClock());
  });
  tearDown(() => db.close());

  Future<String?> metaValue(String key) async =>
      (await (db.select(db.meta)..where((m) => m.key.equals(key))).getSingleOrNull())?.value;
  Future<Peak?> peakRow(String id) => (db.select(db.peaks)..where((p) => p.id.equals(id))).getSingleOrNull();
  List<String> ids(List<RankedPeak> l) => [for (final r in l) r.peak.id];

  group('PeaksRef load', () {
    test('first load fills peaks and stores the version', () async {
      expect(await db.select(db.peaks).get(), hasLength(8));
      expect(await metaValue('peaks_version'), '1');
      final a = await peakRow(pA);
      expect([a?.name, a?.height, a?.prominence, a?.range], ['Alpha', 8000, 3000, 'Himal']);
      expect((await peakRow(pM))?.prominence, isNull);
    });

    test('same or lower version is ignored', () async {
      expect(await PeaksRef.load(db, assetJson: peaksFixtureV1Changed()), isFalse);
      expect((await peakRow(pA))?.height, 8000);
    });

    test('higher version upserts, never deletes, keeps climbs and wishlist', () async {
      final climb = await repo.addClimb(pF, year: 2020, notes: 'keep me');
      await repo.addToWishlist(pD);
      expect(await PeaksRef.load(db, assetJson: peaksFixtureV2()), isTrue);
      expect(await metaValue('peaks_version'), '2');
      expect((await peakRow(pA))?.height, 8001);
      expect(await peakRow(pF), isNotNull, reason: 'peak ids are never removed');
      expect(await peakRow(pN), isNotNull);
      final c = await repo.climbsFor(pF);
      expect([c.single.id, c.single.notes, c.single.updatedAt], [climb.id, 'keep me', climb.updatedAt]);
      expect(await repo.isWishlisted(pD), isTrue);
      expect(ids(await repo.rankedPeaks(const PeakScope.continent('Africa'))), [pN]);
    });

    test('bad asset throws and loads nothing', () async {
      final fresh = AppDb.memory();
      addTearDown(fresh.close);
      await expectLater(PeaksRef.load(fresh, assetJson: '[]'), throwsA(isA<FormatException>()));
      expect(await fresh.select(fresh.peaks).get(), isEmpty);
    });
  });

  group('climbs', () {
    test('addClimb stores all fields, dirty, live', () async {
      final c = await repo.addClimb(pA, year: 2024, month: 5, day: 3, route: 'South Col', partners: 'Tenzing', notes: 'n');
      final row = (await db.select(db.climbs).get()).single;
      expect(row.id, c.id);
      expect(row.id, isNotEmpty);
      expect([row.peakId, row.year, row.month, row.day, row.route, row.partners, row.notes],
          [pA, 2024, 5, 3, 'South Col', 'Tenzing', 'n']);
      expect(row.dirty, isTrue);
      expect(row.deletedAt, isNull);
    });

    test('ids are unique', () async {
      final a = await repo.addClimb(pA, year: 2020);
      final b = await repo.addClimb(pA, year: 2020);
      expect(a.id, isNot(b.id));
    });

    test('validation', () async {
      final now = DateTime.now().toUtc().year;
      Matcher bad = throwsA(isA<ArgumentError>());
      await expectLater(repo.addClimb('peak:Qnope', year: 2020), bad);
      await expectLater(repo.addClimb(pA, year: 1899), bad);
      await expectLater(repo.addClimb(pA, year: now + 2), bad);
      await expectLater(repo.addClimb(pA, year: 2020, month: 0), bad);
      await expectLater(repo.addClimb(pA, year: 2020, month: 13), bad);
      await expectLater(repo.addClimb(pA, year: 2020, month: 1, day: 32), bad);
      await expectLater(repo.addClimb(pA, year: 2020, day: 5), bad);
      await expectLater(repo.addClimb(pA, year: 2020, notes: 'x' * 2001), bad);
      expect(await db.select(db.climbs).get(), isEmpty);
      await repo.addClimb(pA, year: 2020, notes: 'x' * 2000);
      expect(await repo.climbsFor(pA), hasLength(1));
    });

    test('deleteClimb soft-deletes, marks dirty, hides it', () async {
      final c = await repo.addClimb(pA, year: 2020);
      await db.update(db.climbs).write(const ClimbsCompanion(dirty: Value(false)));
      await repo.deleteClimb(c.id);
      final row = (await db.select(db.climbs).get()).single;
      expect(row.deletedAt, isNotNull);
      expect(row.dirty, isTrue);
      expect(row.updatedAt.isAfter(c.updatedAt), isTrue);
      expect(await repo.climbsFor(pA), isEmpty);
    });

    test('climbsFor: newest first, nulls last, only that peak', () async {
      await repo.addClimb(pA, year: 2020);
      await repo.addClimb(pA, year: 2020, month: 5);
      await repo.addClimb(pA, year: 2020, month: 5, day: 3);
      await repo.addClimb(pA, year: 2021);
      await repo.addClimb(pA, year: 2019, month: 12, day: 31);
      await repo.addClimb(pB, year: 2025);
      final l = await repo.climbsFor(pA);
      expect([for (final c in l) [c.year, c.month, c.day]], [
        [2021, null, null],
        [2020, 5, 3],
        [2020, 5, null],
        [2020, null, null],
        [2019, 12, 31],
      ]);
    });
  });

  group('wishlist', () {
    test('add, remove (soft + dirty), re-add uses the same row', () async {
      await repo.addToWishlist(pA);
      expect(await repo.isWishlisted(pA), isTrue);
      expect(await repo.wishlist(), [pA]);
      await db.update(db.wishlist).write(const WishlistCompanion(dirty: Value(false)));
      await repo.removeFromWishlist(pA);
      var row = (await db.select(db.wishlist).get()).single;
      expect([row.deletedAt != null, row.dirty], [true, true]);
      expect(await repo.isWishlisted(pA), isFalse);
      expect(await repo.wishlist(), isEmpty);
      await repo.addToWishlist(pA);
      row = (await db.select(db.wishlist).get()).single;
      expect(row.deletedAt, isNull);
      expect(await repo.wishlist(), [pA]);
    });

    test('first climb clears the wishlist for that peak only', () async {
      await repo.addToWishlist(pA);
      await repo.addToWishlist(pB);
      await db.update(db.wishlist).write(const WishlistCompanion(dirty: Value(false)));
      await repo.addClimb(pA, year: 2023);
      expect(await repo.isWishlisted(pA), isFalse);
      expect(await repo.wishlist(), [pB]);
      final a = await (db.select(db.wishlist)..where((w) => w.peakId.equals(pA))).getSingle();
      expect([a.deletedAt != null, a.dirty], [true, true]);
    });

    test('unknown peak throws', () async {
      await expectLater(repo.addToWishlist('peak:Qnope'), throwsA(isA<ArgumentError>()));
    });
  });

  group('rankedPeaks', () {
    test('world: rank, then prominence desc, then name', () async {
      final l = await repo.rankedPeaks(const PeakScope.world());
      expect(ids(l), [pA, pC, pB, pD, pE, pF, pK, pM]);
      expect([for (final r in l) r.rank], [1, 2, 2, 4, 4, 6, 7, 8]);
    });

    test('continent and country scopes use their own rank', () async {
      expect(ids(await repo.rankedPeaks(const PeakScope.continent('Europe'))), [pD, pE, pF]);
      expect(ids(await repo.rankedPeaks(const PeakScope.country('NPL'))), [pA, pC, pB]);
      final chn = await repo.rankedPeaks(const PeakScope.country('CHN'));
      expect([ids(chn), chn.single.rank], [[pB], 1]);
      expect(await repo.rankedPeaks(const PeakScope.continent('Africa')), isEmpty);
    });

    test('height bounds are inclusive; range filter is exact', () async {
      expect(ids(await repo.rankedPeaks(const PeakScope.world(), minHeight: 6000, maxHeight: 7000)), [pC, pB, pD, pE]);
      expect(ids(await repo.rankedPeaks(const PeakScope.world(), minHeight: 7001)), [pA]);
      expect(ids(await repo.rankedPeaks(const PeakScope.country('NPL'), range: 'Himal')), [pA, pB]);
    });
  });

  test('searchByName: case-insensitive substring, height desc', () async {
    expect([for (final p in await repo.searchByName('HA')) p.id], [pA, pC]);
    expect([for (final p in await repo.searchByName('mount fox')) p.id], [pF]);
    expect(await repo.searchByName('zzz'), isEmpty);
  });

  group('challengeProgress', () {
    Future<void> climbAll(List<String> peaks) async {
      for (final p in peaks) {
        await repo.addClimb(p, year: 2020);
      }
    }

    test('8000: count and ticked list; repeat climbs count once', () async {
      var p = await repo.challengeProgress('8000');
      expect([p.done, p.total, p.ticked, p.complete], [0, 1, <String>[], false]);
      await climbAll([pA, pA, pB]);
      p = await repo.challengeProgress('8000');
      expect([p.done, p.total, p.ticked, p.complete], [1, 1, [pA], true]);
    });

    test('hp counts countries; one peak can tick two', () async {
      await climbAll([pA]);
      final p = await repo.challengeProgress('hp');
      expect([p.done, p.total, p.ticked, p.complete], [2, 3, [pA], false]);
    });

    test('seven: complete at 7 of bass', () async {
      await climbAll([pA, pB, pC, pD, pE, pF]);
      var p = await repo.challengeProgress('seven');
      expect([p.done, p.total, p.complete], [6, 7, false]);
      await climbAll([pK]);
      p = await repo.challengeProgress('seven');
      expect([p.done, p.total, p.complete], [7, 7, true]);
      expect(p.ticked, unorderedEquals([pA, pB, pC, pD, pE, pF, pK]));
    });

    test('seven: complete at 7 of messner', () async {
      await climbAll([pA, pB, pC, pD, pE, pF, pM]);
      final p = await repo.challengeProgress('seven');
      expect([p.done, p.complete], [7, true]);
    });

    test('seven: 6 shared + 1 of each is not double-counted as 8', () async {
      await climbAll([pA, pB, pC, pD, pE, pK, pM]);
      final p = await repo.challengeProgress('seven');
      expect([p.done, p.total, p.complete], [6, 7, false]);
      expect(p.ticked, unorderedEquals([pA, pB, pC, pD, pE, pK, pM]));
    });

    test('soft-deleted climbs do not count', () async {
      await climbAll([pA, pB, pC, pD, pE, pF]);
      final k = await repo.addClimb(pK, year: 2020);
      await repo.deleteClimb(k.id);
      final p = await repo.challengeProgress('seven');
      expect([p.done, p.complete], [6, false]);
      expect(p.ticked, isNot(contains(pK)));
    });

    test('empty challenge and unknown id', () async {
      final p = await repo.challengeProgress('my10');
      expect([p.done, p.total, p.complete], [0, 0, false]);
      await expectLater(repo.challengeProgress('nope'), throwsA(isA<ArgumentError>()));
    });
  });

  group('T-035 tab queries', () {
    test('climbedPeakIds: live climbs only', () async {
      await repo.addClimb(pA, year: 2020);
      await repo.addClimb(pA, year: 2021);
      final b = await repo.addClimb(pB, year: 2020);
      await repo.deleteClimb(b.id);
      expect(await repo.climbedPeakIds(), {pA});
    });

    test('peakCountries from country ranks', () async {
      final m = await repo.peakCountries();
      expect(m[pB], unorderedEquals(['NPL', 'CHN']));
      expect(m[pD], ['CHE']);
      expect(m.length, 8);
    });

    test('challengePeakIds: list, country map values, versions union; unknown throws', () async {
      expect(await repo.challengePeakIds('8000'), [pA]);
      expect(await repo.challengePeakIds('hp'), [pA, pD]);
      expect(await repo.challengePeakIds('seven'), [pA, pB, pC, pD, pE, pF, pK, pM]);
      expect(await repo.challengePeakIds('my10'), isEmpty);
      await expectLater(repo.challengePeakIds('nope'), throwsA(isA<ArgumentError>()));
    });

    test('peaksByIds keeps input order, skips unknown', () async {
      expect([for (final p in await repo.peaksByIds([pD, 'peak:Qx', pA])) p.id], [pD, pA]);
      expect(await repo.peaksByIds(const []), isEmpty);
    });
  });

  test('real asset assets/geo/peaks.v1.json loads and answers queries', () async {
    final real = AppDb.memory();
    addTearDown(real.close);
    expect(await PeaksRef.load(real, assetJson: File('assets/geo/peaks.v1.json').readAsStringSync()), isTrue);
    final r = DriftPeaksRepository(real);
    expect(await real.select(real.peaks).get(), hasLength(3324));
    final world = await r.rankedPeaks(const PeakScope.world());
    expect([world.first.peak.id, world.first.peak.name, world.first.rank], ['peak:Q513', 'Mount Everest', 1]);
    expect((await r.rankedPeaks(const PeakScope.country('MYS'))).first.peak.id, 'peak:Q60967');
    expect([for (final p in await r.searchByName('everest')) p.id], contains('peak:Q513'));
    final seven = await r.challengeProgress('seven');
    expect([seven.done, seven.total], [0, 7]);
    expect((await r.challengeProgress('8000')).total, 14);
    expect((await r.challengeProgress('hp')).total, 197);
    expect((await r.challengeProgress('my10')).total, 10);
  });
}
