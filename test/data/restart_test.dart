// T-009: data survives an app restart (file DB closed and reopened).
// Assumed API: see data_helpers.dart and places_repository_test.dart.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:summit_tracker/data/data.dart';

import 'data_helpers.dart';

void main() {
  test('rows survive close and reopen', () async {
    final dir = await Directory.systemTemp.createTemp('t009_restart');
    addTearDown(() => dir.delete(recursive: true));
    final f = File('${dir.path}/app.sqlite');

    final a = AppDb.file(f);
    final ra = DriftPlacesRepository(a, now: fakeClock());
    await ra.setStatus('MYS', PlaceStatus.been, year: 2021, notes: 'x');
    await ra.setStatus('JPN', PlaceStatus.wishlist);
    await ra.setAreaStatus('MYS_01', 'MYS', PlaceStatus.lived);
    await ra.clear('JPN');
    await a.close();

    final b = AppDb.file(f);
    addTearDown(b.close);
    final rb = DriftPlacesRepository(b, now: fakeClock());
    final l = await rb.list();
    expect(l.map((p) => p.id), ['place:MYS']);
    expect(l.single.year, 2021);
    expect(l.single.notes, 'x');
    expect(await rb.watchAreaStatuses('MYS').first, {'MYS_01': PlaceStatus.lived});
    expect(await b.select(b.places).get(), hasLength(2)); // soft-deleted row kept
  });

  test('countries load twice gives no duplicates', () async {
    final db = await memDb(countries: smallFixture());
    addTearDown(db.close);
    await CountriesRef.load(db, assetJson: smallFixture());
    expect(await db.select(db.countries).get(), hasLength(12));
  });
}
