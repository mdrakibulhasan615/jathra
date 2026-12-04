import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Brightness;
import 'package:summit_tracker/design/design.dart' show AppColors;
import 'package:summit_tracker/geo/geo.dart';
import 'package:summit_tracker/app/map/area_layer.dart';
import 'package:summit_tracker/app/map/country_layer.dart';
import 'package:summit_tracker/app/map/status_colors.dart';

AreaSet _set(List<Area> areas) =>
    AreaSet(source: 't', version: '1', licence: 'CC BY 4.0', areas: areas);

List<Map<String, Object?>> _features(String geojson) {
  final json = jsonDecode(geojson) as Map<String, Object?>;
  expect(json['type'], 'FeatureCollection');
  return (json['features'] as List).cast<Map<String, Object?>>();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('areasToGeoJson', () {
    const square = [Pt(0, 0), Pt(4, 0), Pt(4, 4), Pt(0, 4)];
    const hole = [Pt(1, 1), Pt(2, 1), Pt(2, 2)];
    final fixture = _set([
      const Area(
        id: 'MYS-H-1',
        name: 'One',
        polygons: [
          Polygon(outer: square, holes: [hole]),
          Polygon(outer: [Pt(10, 10), Pt(11, 10), Pt(11, 11)]),
        ],
      ),
      const Area(
        id: 'BRN-VOR-2',
        name: 'Two',
        approximate: true,
        polygons: [Polygon(outer: square)],
      ),
    ]);

    test('one MultiPolygon per area, rings closed, holes kept, [lon, lat]', () {
      final f = _features(areasToGeoJson(fixture));
      expect(f, hasLength(2));
      final g = f[0]['geometry'] as Map<String, Object?>;
      expect(g['type'], 'MultiPolygon');
      final polys = g['coordinates'] as List;
      expect(polys, hasLength(2));
      final rings = polys[0] as List;
      expect(rings, hasLength(2)); // outer first, then the hole
      expect(rings[0], [
        [0, 0],
        [4, 0],
        [4, 4],
        [0, 4],
        [0, 0],
      ]);
      expect((rings[1] as List).first, (rings[1] as List).last);
      expect((rings[1] as List), hasLength(4));
    });

    test('properties: id, name, approximate, iso3', () {
      final f = _features(areasToGeoJson(fixture));
      expect(f[0]['properties'], {
        'id': 'MYS-H-1',
        'name': 'One',
        'approximate': false,
        'iso3': 'MYS',
      });
      expect(f[1]['properties'], {
        'id': 'BRN-VOR-2',
        'name': 'Two',
        'approximate': true,
        'iso3': 'BRN',
      });
    });

    test('extra parts: own feature, same id, `extra` only on extras', () {
      final f = _features(
        areasToGeoJson(
          _set(const [
            Area(
              id: 'MYS-H-9',
              name: 'Isle',
              polygons: [
                Polygon(outer: square),
                Polygon(outer: [Pt(10, 10), Pt(11, 10), Pt(11, 11)]),
              ],
              extraPolygons: {1},
            ),
          ]),
        ),
      );
      expect(f, hasLength(2));
      final p0 = f[0]['properties'] as Map, p1 = f[1]['properties'] as Map;
      expect(p0.containsKey('extra'), isFalse);
      expect(p1['extra'], isTrue);
      expect([p0['id'], p1['id']], ['MYS-H-9', 'MYS-H-9']);
      expect(p1['name'], 'Isle');
      final c1 = (f[1]['geometry'] as Map)['coordinates'] as List;
      expect(c1.single, [
        [
          [10, 10],
          [11, 10],
          [11, 11],
          [10, 10],
        ],
      ]);
      expect(
        _features(areasToGeoJson(fixture))
            .every((x) => !(x['properties'] as Map).containsKey('extra')),
        isTrue,
      );
    });

    test('extra land filter and colour match the basemap land tokens', () {
      expect(extraLandFilter, [
        '==',
        ['get', 'extra'],
        true,
      ]);
      expect(
        extraLandColor(Brightness.light),
        AppColors.forBrightness(Brightness.light).surface,
      );
      expect(
        extraLandColor(Brightness.dark),
        AppColors.forBrightness(Brightness.dark).outline,
      );
    });

    test('empty set and degenerate rings give valid JSON, no crash', () {
      expect(_features(areasToGeoJson(_set(const []))), isEmpty);
      final bad = _set(const [
        Area(
          id: 'X-1',
          name: 'bad',
          polygons: [
            Polygon(outer: [Pt(0, 0), Pt(1, 1)]),
          ],
        ),
      ]);
      expect(_features(areasToGeoJson(bad)), isEmpty);
    });
  });

  group('real assets', () {
    Future<List<Map<String, Object?>>> props(String iso3) async {
      // File, not rootBundle: asset loads hang under the test binding.
      final set = decodeAreas(File(areaAssets[iso3]!).readAsBytesSync());
      return [
        for (final f in _features(areasToGeoJson(set)))
          f['properties'] as Map<String, Object?>,
      ];
    }

    test('Malaysia: 159 unique ids, none approximate', () async {
      final p = await props('MYS');
      // Part C: missed islands add features with the same id and `extra: true`.
      // Labuan has only an extra part. Each id has at most one land and one extra feature.
      final land = p.where((e) => e['extra'] != true).map((e) => e['id']);
      final extra = p.where((e) => e['extra'] == true).map((e) => e['id']);
      expect(land.toSet(), hasLength(land.length));
      expect(extra.toSet(), hasLength(extra.length));
      expect(land.length, 158);
      expect(p.map((e) => e['id']).toSet(), hasLength(159));
      expect(p.every((e) => e['approximate'] == false), isTrue);
      expect(p.every((e) => e['iso3'] == 'MYS'), isTrue);
    });

    test('Brunei: 297 unique ids, all approximate', () async {
      final p = await props('BRN');
      expect(p, hasLength(297));
      expect(p.map((e) => e['id']).toSet(), hasLength(297));
      expect(p.every((e) => e['approximate'] == true), isTrue);
      expect(p.every((e) => e['iso3'] == 'BRN'), isTrue);
    });

    test('pubspec declares every area asset', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      for (final a in areaAssets.values) {
        expect(pubspec, contains('- $a'));
      }
    });

    test('loadAreaSet caches per asset', () {
      final a = areaAssets['BRN']!;
      expect(identical(loadAreaSet(a), loadAreaSet(a)), isTrue);
    });
  });

  group('area expressions (key id)', () {
    final s = {
      'MYS-H-b': Status.been,
      'MYS-H-a': Status.been,
      'MYS-H-c': Status.lived,
      'MYS-H-d': Status.unmarked,
    };

    test('colour: match on id, sorted ids, one branch per status', () {
      final e = fillColorExpression(s, Brightness.light, key: 'id');
      expect(e.take(2), [
        'match',
        ['get', 'id'],
      ]);
      expect(e[2], ['MYS-H-a', 'MYS-H-b']);
      expect(e[4], ['MYS-H-c']);
      expect(e, hasLength(7)); // 2 head + 2 branches x 2 + fallback
    });

    test('opacity: match on id, marked ids only', () {
      expect(fillOpacityExpression(s, 0.8, 'id'), [
        'match',
        ['get', 'id'],
        ['MYS-H-a', 'MYS-H-b', 'MYS-H-c'],
        0.8,
        0,
      ]);
    });

    test('default key stays iso3', () {
      expect(fillOpacityExpression({'FRA': Status.been})[1], ['get', 'iso3']);
    });
  });
}
