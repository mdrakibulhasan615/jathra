// T-013 data export builder (written first). API the Builder writes:
//  lib/app/account/export.dart:
//  Map<String, Object?> buildExport({required DateTime exportedAt, required List<Place> places,
//    required List<AreaMark> areaMarks, required Map<String, Object?> settings, String? email, List<Photo>? photos})
//  Keys: schema_version (int 1), exported_at (ISO UTC), account ({email} or null), places, area_marks,
//  settings, photos (metadata list, [] when null), photo_files ('not included'). Tombstones never exported.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:summit_tracker/app/account/export.dart';
import 'package:summit_tracker/data/data.dart';
import 'package:summit_tracker/photos/photo_store.dart';

void main() {
  late AppDb db;
  late DriftPlacesRepository repo;
  final at = DateTime.utc(2026, 12, 5, 10);

  setUp(() async {
    db = AppDb.memory();
    repo = DriftPlacesRepository(db);
    await repo.setStatus('MYS', PlaceStatus.been, year: 2020, visits: 3, notes: 'KL trip');
    await repo.setStatus('JPN', PlaceStatus.wishlist);
    await repo.setStatus('FRA', PlaceStatus.lived);
    await repo.clear('FRA'); // tombstone
    await repo.setAreaStatus('MYS_01', 'MYS', PlaceStatus.been);
  });
  tearDown(() => db.close());

  Future<Map<String, Object?>> build({String? email, List<Photo>? photos, bool withTombstones = false}) async =>
      buildExport(
        exportedAt: at,
        places: withTombstones ? await db.select(db.places).get() : await repo.list(),
        areaMarks: await db.select(db.areaMarks).get(),
        settings: const {'include_territories': true, 'map_look': 'dark'},
        email: email,
        photos: photos,
      );

  final photo = Photo(
    id: 'p1',
    placeId: 'place:MYS',
    path: 'u/p1.jpg',
    thumbPath: 'u/p1_t.jpg',
    bytes: 120000,
    width: 1600,
    height: 1200,
    createdAt: DateTime.utc(2026, 12, 1),
    caption: 'Towers',
  );

  test('schema version, exportedAt, photo files note', () async {
    final m = await build();
    expect(m['schema_version'], 1);
    expect(m['exported_at'], at.toIso8601String());
    expect(m['photo_files'], 'not included');
  });

  test('all mark fields: ids, status, year, visits, notes', () async {
    final places = (await build())['places']! as List;
    final mys = places.cast<Map<String, Object?>>().singleWhere((p) => p['id'] == 'place:MYS');
    expect(mys['country_id'], 'MYS');
    expect(mys['status'], 'been');
    expect(mys['year'], 2020);
    expect(mys['visit_count'], 3);
    expect(mys['notes'], 'KL trip');
    expect(mys['created_at'], isA<String>());
    expect(mys['updated_at'], isA<String>());
    expect(places.map((p) => (p as Map)['id']), unorderedEquals(['place:MYS', 'place:JPN']));
    final areas = (await build())['area_marks']! as List;
    expect(areas.single, containsPair('area_id', 'MYS_01'));
    expect(areas.single, containsPair('status', 'been'));
  });

  test('deleted marks are never exported', () async {
    final places = (await build(withTombstones: true))['places']! as List;
    expect(places.map((p) => (p as Map)['id']), isNot(contains('place:FRA')));
  });

  test('settings are included', () async {
    expect((await build())['settings'], {'include_territories': true, 'map_look': 'dark'});
  });

  test('guest: no account, no photos', () async {
    final m = await build();
    expect(m['account'], isNull);
    expect(m['photos'], isEmpty);
  });

  test('signed in: email and photo metadata', () async {
    final m = await build(email: 'a@test.invalid', photos: [photo]);
    expect(m['account'], {'email': 'a@test.invalid'});
    final p = (m['photos']! as List).single as Map;
    expect(p['id'], 'p1');
    expect(p['place_id'], 'place:MYS');
    expect(p['caption'], 'Towers');
    expect(p['bytes'], 120000);
    expect(p['width'], 1600);
    expect(p['height'], 1200);
    expect(p['created_at'], DateTime.utc(2026, 12, 1).toIso8601String());
  });

  test('JSON-encodable and round-trips', () async {
    final m = await build(email: 'a@test.invalid', photos: [photo]);
    final text = jsonEncode(m);
    expect(jsonDecode(text), m);
  });
}
