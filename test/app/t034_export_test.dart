// T-034 tests first: export JSON includes climbs + peak wishlist (SAFE-03).
// API the Builder adds to buildExport (lib/app/account/export.dart):
//   List<Climb>? climbs, List<WishlistEntry>? wishlist   (optional; [] when null)
//   keys: 'climbs' -> [{id, peak_id, year, month, day, route, partners, notes, created_at, updated_at}]
//         'peak_wishlist' -> [{peak_id, created_at, updated_at}]
//   Tombstones never exported. schema_version stays 1 (new keys only). settings_tab passes all rows.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:summit_tracker/app/account/export.dart';
import 'package:summit_tracker/data/data.dart';

import '../data/data_helpers.dart';
import '../data/peaks_helpers.dart';

void main() {
  late AppDb db;
  late DriftPeaksRepository peaks;
  late Climb kept;

  setUp(() async {
    db = AppDb.memory();
    await PeaksRef.load(db, assetJson: peaksFixtureV1());
    peaks = DriftPeaksRepository(db, now: fakeClock(DateTime.utc(2026, 3, 1)));
    kept = await peaks.addClimb(pA, year: 2019, month: 5, route: 'South Col', partners: 'Ang', notes: 'cold');
    final gone = await peaks.addClimb(pB, year: 2020);
    await peaks.deleteClimb(gone.id);
    await peaks.addToWishlist(pC);
    await peaks.addToWishlist(pD);
    await peaks.removeFromWishlist(pD);
  });
  tearDown(() => db.close());

  Future<Map<String, Object?>> build({bool withPeaks = true}) async => buildExport(
        exportedAt: DateTime.utc(2026, 12, 5),
        places: const [],
        areaMarks: const [],
        settings: const {},
        climbs: withPeaks ? await db.select(db.climbs).get() : null,
        wishlist: withPeaks ? await db.select(db.wishlist).get() : null,
      );

  test('climbs: all fields, tombstones left out', () async {
    final list = ((await build())['climbs']! as List).cast<Map<String, Object?>>();
    expect(list, hasLength(1));
    final c = list.single;
    expect(c['id'], kept.id);
    expect(c['peak_id'], pA);
    expect(c['year'], 2019);
    expect(c['month'], 5);
    expect(c['day'], isNull);
    expect(c['route'], 'South Col');
    expect(c['partners'], 'Ang');
    expect(c['notes'], 'cold');
    expect(c['created_at'], kept.createdAt.toUtc().toIso8601String());
    expect(c['updated_at'], kept.updatedAt.toUtc().toIso8601String());
  });

  test('peak_wishlist: live entries only', () async {
    final list = ((await build())['peak_wishlist']! as List).cast<Map<String, Object?>>();
    expect(list.map((w) => w['peak_id']), [pC]);
    expect(list.single['created_at'], isA<String>());
    expect(list.single['updated_at'], isA<String>());
  });

  test('null lists export as []', () async {
    final m = await build(withPeaks: false);
    expect(m['climbs'], isEmpty);
    expect(m['peak_wishlist'], isEmpty);
  });

  test('JSON round-trip', () async {
    final m = await build();
    expect(jsonDecode(jsonEncode(m)), m);
  });
}
