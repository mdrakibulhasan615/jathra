// T-009 tests (written first). Assumed API: see data_helpers.dart, plus
//  PlaceStatus {been, lived, wishlist, unmarked}
//  DriftPlacesRepository(AppDb, {DateTime Function()? now}) implements PlacesRepository
//  Future<void> setStatus(String countryId, PlaceStatus s, {int? year, int? visits, String? notes})
//  Future<void> clear(String countryId); Future<List<Place>> list();
//  Stream<Map<String, PlaceStatus>> watchStatuses(); Stream<Stats> watchStats({bool includeTerritories=false})
//  Future<String> exportJson() (JSON text); Future<void> deleteAll(); Future<List<Place>> dirtyRows();
//  Future<void> markSynced(List<String> ids, DateTime upTo)
//  setAreaStatus(areaId, countryId, status), clearArea(areaId), watchAreaStatuses(countryId): Stream<Map<String,PlaceStatus>>
//  remapAreaIds(Map<String,String> legacyToNew): Future<void>
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:summit_tracker/data/data.dart';

import 'data_helpers.dart';

void main() {
  late AppDb db;
  late DriftPlacesRepository repo;

  setUp(() async {
    db = await memDb(countries: smallFixture());
    repo = DriftPlacesRepository(db, now: fakeClock());
  });
  tearDown(() => db.close());

  group('set / clear / list', () {
    test('set then list', () async {
      await repo.setStatus('MYS', PlaceStatus.been, year: 2020, visits: 2, notes: 'KL');
      final l = await repo.list();
      expect(l, hasLength(1));
      expect(l.single.id, 'place:MYS');
      expect(l.single.countryId, 'MYS');
      expect(l.single.status, PlaceStatus.been);
      expect(l.single.year, 2020);
      expect(l.single.visitCount, 2);
      expect(l.single.notes, 'KL');
    });

    test('get returns the live row only (T-010)', () async {
      expect(await repo.get('MYS'), isNull);
      await repo.setStatus('MYS', PlaceStatus.lived, year: 2021, notes: 'n');
      final p = await repo.get('MYS');
      expect([p?.status, p?.year, p?.visitCount, p?.notes], [PlaceStatus.lived, 2021, 1, 'n']);
      await repo.clear('MYS');
      expect(await repo.get('MYS'), isNull);
    });

    test('clear hides the row', () async {
      await repo.setStatus('MYS', PlaceStatus.been);
      await repo.clear('MYS');
      expect(await repo.list(), isEmpty);
    });

    test('setStatus unmarked acts like clear', () async {
      await repo.setStatus('MYS', PlaceStatus.been);
      await repo.setStatus('MYS', PlaceStatus.unmarked);
      expect(await repo.list(), isEmpty);
    });

    test('re-set after clear: same id, one row, deleted_at cleared', () async {
      await repo.setStatus('MYS', PlaceStatus.been);
      await repo.clear('MYS');
      await repo.setStatus('MYS', PlaceStatus.lived);
      final all = await db.select(db.places).get();
      expect(all, hasLength(1));
      expect(all.single.id, 'place:MYS');
      expect(all.single.deletedAt, isNull);
      expect(all.single.status, PlaceStatus.lived);
    });

    test('watchStatuses emits a map by country id', () async {
      await repo.setStatus('MYS', PlaceStatus.been);
      await repo.setStatus('JPN', PlaceStatus.wishlist);
      expect(await repo.watchStatuses().first, {'MYS': PlaceStatus.been, 'JPN': PlaceStatus.wishlist});
    });
  });

  group('soft delete and sync flags', () {
    test('set marks the row dirty', () async {
      await repo.setStatus('MYS', PlaceStatus.been);
      expect((await repo.dirtyRows()).single.id, 'place:MYS');
    });

    test('clear sets deleted_at and dirty; list and exportJson hide it', () async {
      await repo.setStatus('MYS', PlaceStatus.been);
      await repo.setStatus('JPN', PlaceStatus.been);
      final ids = (await repo.dirtyRows()).map((p) => p.id).toList();
      await repo.markSynced(ids, DateTime.utc(2100));
      expect(await repo.dirtyRows(), isEmpty);
      await repo.clear('MYS');
      final row = (await db.select(db.places).get()).firstWhere((p) => p.id == 'place:MYS');
      expect(row.deletedAt, isNotNull);
      expect(row.dirty, isTrue);
      expect((await repo.dirtyRows()).map((p) => p.id), ['place:MYS']);
      expect((await repo.list()).map((p) => p.id), ['place:JPN']);
      final json = await repo.exportJson();
      expect(json, contains('JPN'));
      expect(json, isNot(contains('MYS')));
    });

    test('markSynced clears dirty only for rows with updated_at <= upTo', () async {
      await repo.setStatus('MYS', PlaceStatus.been); // 2026-01-01 00:00:00
      await repo.setStatus('JPN', PlaceStatus.been); // +1 s
      await repo.markSynced(['place:MYS', 'place:JPN'], DateTime.utc(2026, 1, 1));
      expect((await repo.dirtyRows()).map((p) => p.id), ['place:JPN']);
    });

    test('deleteAll removes every row, area marks too', () async {
      await repo.setStatus('MYS', PlaceStatus.been);
      await repo.setAreaStatus('MYS_01', 'MYS', PlaceStatus.been);
      await repo.deleteAll();
      expect(await db.select(db.places).get(), isEmpty);
      expect(await db.select(db.areaMarks).get(), isEmpty);
    });
  });

  group('stats', () {
    Future<Stats> stats({bool terr = false}) => repo.watchStats(includeTerritories: terr).first;

    test('been and lived count, wishlist does not', () async {
      await repo.setStatus('MYS', PlaceStatus.been);
      await repo.setStatus('JPN', PlaceStatus.lived);
      await repo.setStatus('FRA', PlaceStatus.wishlist);
      expect((await stats()).countries, 2);
    });

    test('continents counted, wishlist continent not', () async {
      await repo.setStatus('MYS', PlaceStatus.been);
      await repo.setStatus('JPN', PlaceStatus.been); // same continent
      await repo.setStatus('FRA', PlaceStatus.lived);
      await repo.setStatus('KEN', PlaceStatus.wishlist);
      expect((await stats()).continents, 2);
    });

    test('percent = countries / total (fraction)', () async {
      await repo.setStatus('MYS', PlaceStatus.been);
      final s = await stats();
      expect(s.total, 10); // small fixture: 10 counts_by_default (KOS included)
      expect(s.percent, closeTo(0.1, 1e-9));
    });

    test('territory switch changes the total, default is without', () async {
      expect((await stats()).total, 10);
      expect((await stats(terr: true)).total, 11); // + CYN, never ATA
    });

    test('territory marks count only with the switch', () async {
      await repo.setStatus('CYN', PlaceStatus.been);
      expect((await stats()).countries, 0);
      expect((await stats(terr: true)).countries, 1);
    });

    test('Antarctica never in the total', () async {
      await repo.setStatus('ATA', PlaceStatus.been);
      expect((await stats(terr: true)).total, 11);
      expect((await stats()).countries, 0);
    });

    test('total is 197 by default with the full fixture', () async {
      final full = await memDb(countries: fullFixture());
      addTearDown(full.close);
      final r = DriftPlacesRepository(full, now: fakeClock());
      expect((await r.watchStats().first).total, 197);
      expect((await r.watchStats(includeTerritories: true).first).total, 201);
    });

    test('empty db gives zero percent', () async {
      expect((await stats()).percent, 0);
    });
  });

  group('area marks', () {
    test('stable id mark:<area_id>, listed per country', () async {
      await repo.setAreaStatus('MYS_01', 'MYS', PlaceStatus.been);
      await repo.setAreaStatus('JPN_01', 'JPN', PlaceStatus.lived);
      expect((await db.select(db.areaMarks).get()).map((m) => m.id).toSet(), {'mark:MYS_01', 'mark:JPN_01'});
      expect(await repo.watchAreaStatuses('MYS').first, {'MYS_01': PlaceStatus.been});
    });

    test('clearArea soft deletes and re-set revives the same id', () async {
      await repo.setAreaStatus('MYS_01', 'MYS', PlaceStatus.been);
      await repo.clearArea('MYS_01');
      var rows = await db.select(db.areaMarks).get();
      expect(rows.single.deletedAt, isNotNull);
      expect(rows.single.dirty, isTrue);
      expect(await repo.watchAreaStatuses('MYS').first, isEmpty);
      await repo.setAreaStatus('MYS_01', 'MYS', PlaceStatus.lived);
      rows = await db.select(db.areaMarks).get();
      expect(rows, hasLength(1));
      expect(rows.single.deletedAt, isNull);
    });

    test('remapAreaIds rewrites ids and sets dirty', () async {
      await repo.setAreaStatus('old_1', 'MYS', PlaceStatus.been);
      await repo.setAreaStatus('keep_1', 'MYS', PlaceStatus.been);
      await repo.markSynced(['mark:old_1', 'mark:keep_1'], DateTime.utc(2100));
      final res = await repo.remapAreaIds({'old_1': 'new_1'});
      expect(res.remapped, 1);
      final rows = {for (final m in await db.select(db.areaMarks).get()) m.id: m};
      expect(rows.keys.toSet(), {'mark:new_1', 'mark:keep_1'});
      expect(rows['mark:new_1']!.areaId, 'new_1');
      expect(rows['mark:new_1']!.dirty, isTrue);
      expect(rows['mark:keep_1']!.dirty, isFalse);
    });
  });

  group('setStatus on an existing row', () {
    test('live row: a status change keeps year, notes and visits', () async {
      await repo.setStatus('MYS', PlaceStatus.wishlist, year: 2020, visits: 3, notes: 'n');
      await repo.setStatus('MYS', PlaceStatus.been);
      final p = (await repo.list()).single;
      expect([p.status, p.year, p.visitCount, p.notes], [PlaceStatus.been, 2020, 3, 'n']);
      await repo.setStatus('MYS', PlaceStatus.been, notes: 'm');
      expect((await repo.list()).single.year, 2020);
      expect((await repo.list()).single.notes, 'm');
    });
    test('tombstone: re-set starts fresh, created_at is kept', () async {
      await repo.setStatus('MYS', PlaceStatus.been, year: 2020, visits: 3, notes: 'n');
      final created = (await repo.list()).single.createdAt;
      await repo.clear('MYS');
      await repo.setStatus('MYS', PlaceStatus.lived);
      final p = (await repo.list()).single;
      expect([p.status, p.year, p.visitCount, p.notes], [PlaceStatus.lived, null, 1, null]);
      expect(p.createdAt, created);
    });
  });

  test('SHN with the territory switch never adds a 7th continent', () async {
    final real = await memDb(countries: File('assets/geo/countries.v1.json').readAsStringSync());
    addTearDown(real.close);
    final r = DriftPlacesRepository(real, now: fakeClock());
    await r.setStatus('SHN', PlaceStatus.been);
    await r.setStatus('MYS', PlaceStatus.been);
    final s = await r.watchStats(includeTerritories: true).first;
    expect(s.continents, 2); // Africa + Asia
  });

  test('deleteAll resets the back-up prompt', () async {
    final g = GuestService(db);
    for (var i = 0; i < 10; i++) {
      await repo.setAreaStatus('A$i', 'MYS', PlaceStatus.been);
    }
    final id = await g.guestId;
    await g.dismissBackupPrompt();
    for (var i = 10; i < 50; i++) {
      await repo.setAreaStatus('A$i', 'MYS', PlaceStatus.been);
    }
    await repo.deleteAll();
    for (var i = 0; i < 10; i++) {
      await repo.setAreaStatus('A$i', 'MYS', PlaceStatus.been);
    }
    expect(await g.shouldPromptBackup(signedIn: false), isTrue);
    expect(await g.guestId, id);
  });

  group('dirtyAreaMarks', () {
    test('listed after set, cleared by markSynced, newer mark stays dirty', () async {
      await repo.setAreaStatus('a', 'MYS', PlaceStatus.been); // 2026-01-01 00:00:00
      await repo.setAreaStatus('b', 'MYS', PlaceStatus.been); // +1 s
      expect((await repo.dirtyAreaMarks()).map((m) => m.id), ['mark:a', 'mark:b']);
      await repo.markSynced(['mark:a', 'mark:b'], DateTime.utc(2026, 1, 1));
      expect((await repo.dirtyAreaMarks()).map((m) => m.id), ['mark:b']);
      await repo.markSynced(['mark:b'], DateTime.utc(2100));
      expect(await repo.dirtyAreaMarks(), isEmpty);
    });
    test('a tombstone from clearArea is listed', () async {
      await repo.setAreaStatus('a', 'MYS', PlaceStatus.been);
      await repo.markSynced(['mark:a'], DateTime.utc(2100));
      await repo.clearArea('a');
      final l = await repo.dirtyAreaMarks();
      expect(l.single.id, 'mark:a');
      expect(l.single.deletedAt, isNotNull);
    });
  });

  group('input validation', () {
    test('year range', () async {
      await repo.setStatus('MYS', PlaceStatus.been, year: 1900);
      await repo.setStatus('MYS', PlaceStatus.been, year: DateTime.now().toUtc().year + 1);
      expect(() => repo.setStatus('MYS', PlaceStatus.been, year: 1899), throwsArgumentError);
      expect(() => repo.setStatus('MYS', PlaceStatus.been, year: DateTime.now().toUtc().year + 2),
          throwsArgumentError);
    });
    test('visits range', () async {
      await repo.setStatus('MYS', PlaceStatus.been, visits: 0);
      await repo.setStatus('MYS', PlaceStatus.been, visits: 100000);
      expect(() => repo.setStatus('MYS', PlaceStatus.been, visits: -1), throwsArgumentError);
      expect(() => repo.setStatus('MYS', PlaceStatus.been, visits: 100001), throwsArgumentError);
    });
    test('notes length', () async {
      await repo.setStatus('MYS', PlaceStatus.been, notes: 'x' * 20000);
      expect(() => repo.setStatus('MYS', PlaceStatus.been, notes: 'x' * 20001), throwsArgumentError);
    });
    test('unknown country id throws when countries are loaded', () async {
      expect(() => repo.setStatus('ZZZ', PlaceStatus.been), throwsArgumentError);
      expect(() => repo.setAreaStatus('a', 'ZZZ', PlaceStatus.been), throwsArgumentError);
      expect(await repo.list(), isEmpty);
    });
    test('unknown country id is accepted when the countries table is empty', () async {
      final bare = AppDb.memory();
      addTearDown(bare.close);
      await DriftPlacesRepository(bare, now: fakeClock()).setStatus('ZZZ', PlaceStatus.been);
    });
  });

  group('remapAreaIds rules', () {
    Future<Map<String, AreaMark>> rows() async => {for (final m in await db.select(db.areaMarks).get()) m.areaId: m};

    test('chain a->b, b->c moves each row once', () async {
      await repo.setAreaStatus('a', 'MYS', PlaceStatus.been);
      await repo.setAreaStatus('b', 'MYS', PlaceStatus.lived);
      final r = await repo.remapAreaIds({'a': 'b', 'b': 'c'});
      expect(r.remapped, 2);
      final m = await rows();
      expect(m.keys.toSet(), {'b', 'c'});
      expect(m['b']!.status, PlaceStatus.been);
      expect(m['c']!.status, PlaceStatus.lived);
    });

    test('swap a<->b', () async {
      await repo.setAreaStatus('a', 'MYS', PlaceStatus.been);
      await repo.setAreaStatus('b', 'MYS', PlaceStatus.lived);
      final r = await repo.remapAreaIds({'a': 'b', 'b': 'a'});
      expect(r.remapped, 2);
      final m = await rows();
      expect(m['a']!.status, PlaceStatus.lived);
      expect(m['b']!.status, PlaceStatus.been);
      expect(m['a']!.id, 'mark:a');
    });

    test('live target blocks the pair', () async {
      await repo.setAreaStatus('a', 'MYS', PlaceStatus.been);
      await repo.setAreaStatus('b', 'MYS', PlaceStatus.lived);
      final r = await repo.remapAreaIds({'a': 'b'});
      expect(r.remapped, 0);
      expect(r.skippedTargetExists, ['a']);
      final m = await rows();
      expect(m['a']!.status, PlaceStatus.been);
      expect(m['b']!.status, PlaceStatus.lived);
    });

    test('tombstone target is replaced and the row is dirty', () async {
      await repo.setAreaStatus('a', 'MYS', PlaceStatus.been);
      await repo.setAreaStatus('b', 'MYS', PlaceStatus.lived);
      await repo.clearArea('b');
      await repo.markSynced(['mark:a', 'mark:b'], DateTime.utc(2100));
      final r = await repo.remapAreaIds({'a': 'b'});
      expect(r.remapped, 1);
      final m = await rows();
      expect(m.keys.toSet(), {'b'});
      expect(m['b']!.status, PlaceStatus.been);
      expect(m['b']!.deletedAt, isNull);
      expect(m['b']!.dirty, isTrue);
    });

    test('missing old id is ignored and reported', () async {
      final r = await repo.remapAreaIds({'nope': 'x'});
      expect(r.remapped, 0);
      expect(r.skippedMissing, ['nope']);
      expect(await rows(), isEmpty);
    });

    test('5000 pairs in one transaction under 300 ms', () async {
      Future<void> seed(String p) => db.batch((b) => b.insertAll(db.areaMarks, [
            for (var i = 0; i < 5000; i++)
              AreaMarksCompanion.insert(
                  id: 'mark:$p$i', areaId: '$p$i', countryId: 'MYS', status: PlaceStatus.been, updatedAt: DateTime.utc(2026)),
          ]));
      // Untimed warm-up on separate ids: the JIT and SQLite are warm before the timed run.
      await seed('w');
      expect((await repo.remapAreaIds({for (var i = 0; i < 5000; i++) 'w$i': 'v$i'})).remapped, 5000);
      await seed('o');
      final sw = Stopwatch()..start();
      final r = await repo.remapAreaIds({for (var i = 0; i < 5000; i++) 'o$i': 'n$i'});
      expect(r.remapped, 5000);
      expect(sw.elapsedMilliseconds, lessThan(300));
    });
  });

  test('performance: 1000 marks insert + list + stats under 1 s', () async {
    // Untimed warm-up on a fresh DB: the JIT and SQLite are warm before the timed run.
    final warm = await memDb(countries: smallFixture());
    final warmRepo = DriftPlacesRepository(warm, now: fakeClock());
    for (var i = 0; i < 1000; i++) {
      await warmRepo.setAreaStatus('A$i', 'MYS', PlaceStatus.been);
    }
    await warmRepo.list();
    await warmRepo.watchStats().first;
    await warm.close();
    final sw = Stopwatch()..start();
    for (var i = 0; i < 1000; i++) {
      await repo.setAreaStatus('A$i', 'MYS', PlaceStatus.been);
    }
    await repo.list();
    await repo.watchStats().first;
    expect(sw.elapsedMilliseconds, lessThan(1000));
  });
}
