// T-033 Tester: guest bootstrap loads peaks; bad peaks asset never blocks start; PeaksRef.load cost (printed).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:summit_tracker/app/bootstrap.dart';
import 'package:summit_tracker/data/data.dart';

void main() {
  String countries() => File('assets/geo/countries.v1.json').readAsStringSync();
  String peaks() => File('assets/geo/peaks.v1.json').readAsStringSync();

  test('guest bootstrap (no account) loads peaks; climbs + wishlist work; restart keeps them', () async {
    final dir = Directory.systemTemp.createTempSync('t033_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/app.sqlite');
    Future<AppServices> boot() => bootstrap(
          openDb: () => AppDb.file(file),
          loadCountriesJson: () async => countries(),
          loadCentersJson: () async => '{}',
          loadPeaksJson: () async => peaks(),
          account: (_, _) async => null,
        );

    var s = await boot();
    expect(s.account, isNull);
    expect(await s.db.select(s.db.peaks).get(), hasLength(3324));
    final repo = DriftPeaksRepository(s.db);
    await repo.addToWishlist('peak:Q60967');
    await repo.addClimb('peak:Q513', year: 2020);
    await s.db.close();

    s = await boot();
    addTearDown(s.db.close);
    final r2 = DriftPeaksRepository(s.db);
    expect(await r2.climbsFor('peak:Q513'), hasLength(1));
    expect(await r2.wishlist(), ['peak:Q60967']);
  });

  test('bad peaks asset does not block bootstrap', () async {
    final s = await bootstrap(
      openDb: AppDb.memory,
      loadCountriesJson: () async => countries(),
      loadCentersJson: () async => '{}',
      loadPeaksJson: () async => '{"version":',
      account: (_, _) async => null,
    );
    addTearDown(s.db.close);
    expect(await s.db.select(s.db.peaks).get(), isEmpty);
    expect(await s.db.select(s.db.countries).get(), isNotEmpty);
  });

  test('timing: PeaksRef.load first load and same-version start (JIT, host; not device)', () async {
    final json = peaks();
    final db = AppDb.memory();
    addTearDown(db.close);
    await db.select(db.meta).get(); // open DB outside the timed part
    final sw = Stopwatch()..start();
    expect(await PeaksRef.load(db, assetJson: json), isTrue);
    final first = sw.elapsedMilliseconds;
    sw.reset();
    expect(await PeaksRef.load(db, assetJson: json), isFalse);
    final again = sw.elapsedMilliseconds;
    // ignore: avoid_print
    print('T033_TIMING first_load_ms=$first same_version_ms=$again asset_bytes=${json.length}');
  });
}
