import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:summit_tracker/geo/geo.dart';

import 'geo_fixtures.dart';

AreaSet withLegacy() => AreaSet(
  source: 's',
  version: '1',
  licence: 'l',
  areas: [
    Area(id: 'NEW-1', name: 'One', polygons: [lShape]),
    Area(id: 'NEW-2', name: 'Two', polygons: [lShape]),
  ],
  legacyIds: const {'OLD-1': 'NEW-1', 'OLDER-1': 'NEW-1'},
);

/// Newest asset file by name (the version is a date in the name).
File newest(String prefix) {
  final files = Directory('assets/geo')
      .listSync()
      .whereType<File>()
      .where((f) {
        final n = f.uri.pathSegments.last;
        return n.startsWith(prefix) && n.endsWith('.json.gz');
      })
      .toList()
    ..sort((a, b) => a.path.compareTo(b.path));
  return files.last;
}

void main() {
  test('legacyIds round trip and resolve', () {
    final s = decodeAreas(encodeAreas(withLegacy()));
    expect(s.legacyIds, {'OLD-1': 'NEW-1', 'OLDER-1': 'NEW-1'});
    expect(s.resolve('OLD-1')?.id, 'NEW-1');
    expect(s.resolve('OLDER-1')?.id, 'NEW-1');
    expect(s.resolve('NEW-2')?.id, 'NEW-2');
    expect(s.resolve('unknown'), isNull);
  });

  for (final prefix in ['MYS_adm2.v', 'BRN_vor.v']) {
    test('committed $prefix asset decodes with empty legacyIds', () {
      final s = decodeAreas(newest(prefix).readAsBytesSync());
      expect(s.areas, isNotEmpty);
      expect(s.legacyIds, isEmpty);
    });
  }

  test('every manifest asset (first builds) decodes with empty legacyIds', () {
    final list = manifestCountries();
    expect(list, isNotEmpty, reason: 'areas_manifest.json missing');
    for (final c in list) {
      final s = decodeAreas(
        File('assets/geo/${c['file']}').readAsBytesSync(),
      );
      expect(s.areas, isNotEmpty, reason: '${c['file']}');
      expect(s.legacyIds, isEmpty, reason: '${c['file']}');
    }
  });
}
