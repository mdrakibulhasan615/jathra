import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:summit_tracker/geo/geo.dart';

import 'geo_fixtures.dart';

AreaSet sample() => AreaSet(
  source: 'geoBoundaries',
  version: '6.0.0',
  licence: 'CC BY 4.0',
  areas: [
    Area(id: 'MYS-ADM2-a', name: 'Alpha', polygons: [lShape]),
    Area(
      id: 'BRN-VOR-1',
      name: 'Rough',
      polygons: [
        Polygon(outer: rect(0, 0, 10, 10), holes: [rect(2, 2, 4, 4)]),
      ],
      approximate: true,
    ),
  ],
  legacyIds: const {'MYS-ADM2-old': 'MYS-ADM2-a'},
);

Uint8List gz(Object json) =>
    Uint8List.fromList(gzip.encode(utf8.encode(jsonEncode(json))));

void main() {
  test('round trip keeps everything', () {
    final back = decodeAreas(encodeAreas(sample()));
    final s = sample();
    expect(back.source, s.source);
    expect(back.version, s.version);
    expect(back.licence, s.licence);
    expect(back.legacyIds, s.legacyIds);
    expect(back.areas.map((a) => a.id), s.areas.map((a) => a.id));
    expect(back.areas[1].approximate, isTrue);
    expect(back.areas[0].approximate, isFalse);
    expect(back.areas[1].polygons.single.holes, hasLength(1));
    expect(polygonArea(back.areas[0].polygons.single), closeTo(75, 1e-6));
  });

  test(
    'extra polygon indices round trip; v1 files without them still load',
    () {
      final s = AreaSet(
        source: 's',
        version: '1',
        licence: 'l',
        areas: [
          Area(
            id: 'A',
            name: 'a',
            polygons: [lShape, lShape],
            extraPolygons: const {1},
          ),
        ],
      );
      expect(decodeAreas(encodeAreas(s)).areas.single.extraPolygons, {1});
      expect(
        decodeAreas(encodeAreas(sample())).areas
            .every((a) => a.extraPolygons.isEmpty),
        isTrue,
      );
      final bad = {
        'version': 1,
        'source': 's',
        'dataVersion': '1',
        'licence': 'l',
        'legacy_ids': {},
        'areas': [
          {
            'id': 'A',
            'name': 'a',
            'extra': [3],
            'polygons': [
              [
                [0, 0, 1, 0, 1, 1],
              ],
            ],
          },
        ],
      };
      expect(() => decodeAreas(gz(bad)), throwsA(isA<AreaFormatException>()));
    },
  );

  test('bad file throws AreaFormatException', () {
    expect(
      () => decodeAreas(Uint8List.fromList([1, 2, 3, 4])),
      throwsA(isA<AreaFormatException>()),
    );
    expect(
      () => decodeAreas(gz({'hello': 'world'})),
      throwsA(isA<AreaFormatException>()),
    );
  });

  test('unknown version is rejected', () {
    expect(
      () => decodeAreas(gz({'version': 999, 'areas': []})),
      throwsA(isA<AreaFormatException>()),
    );
  });

  test('legacy_ids lookup resolves an old ID to the new area', () {
    final s = decodeAreas(encodeAreas(sample()));
    expect(s.resolve('MYS-ADM2-old')?.id, 'MYS-ADM2-a');
    expect(s.resolve('MYS-ADM2-a')?.id, 'MYS-ADM2-a');
    expect(s.resolve('nope'), isNull);
  });
}
