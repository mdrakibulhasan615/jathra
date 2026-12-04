// T-010 review: Antarctica cap on the flat Mercator map (real NE 50m asset).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:summit_tracker/app/map/country_layer.dart';

void main() {
  final raw = File(countries50mAsset).readAsStringSync();
  final prepared = jsonDecode(
    prepareCountries(raw, clampForMercator: true),
  ) as Map<String, Object?>;
  final features = (prepared['features']! as List).cast<Map<String, Object?>>();

  Iterable<List<Object?>> rings(Map<String, Object?> g) sync* {
    final c = g['coordinates']! as List;
    final polys = g['type'] == 'Polygon' ? [c] : c;
    for (final p in polys) {
      yield* (p as List).cast<List<Object?>>();
    }
  }

  test('ATA: no point past the Mercator limit; one clean edge at both 180 and -180', () {
    final ata = features.singleWhere(
      (f) => (f['properties']! as Map)['iso3'] == 'ATA',
    );
    final pts = [
      for (final r in rings(ata['geometry']! as Map<String, Object?>))
        for (final p in r) (p! as List).cast<num>(),
    ];
    expect(pts.every((p) => p[1] >= -mercatorMaxLat), isTrue);
    bool onEdge(int i) => pts[i][1] == -mercatorMaxLat;
    // The cap: (180, edge) straight to (-180, edge). Coast points past the limit also clamp.
    final cap = [
      for (var i = 0; i + 1 < pts.length; i++)
        if (onEdge(i) && onEdge(i + 1)) [pts[i][0], pts[i + 1][0]],
    ];
    expect(cap, contains(equals([180, -180])));
    for (var i = 1; i + 1 < pts.length; i++) {
      expect(
        onEdge(i - 1) && onEdge(i) && onEdge(i + 1),
        isFalse,
        reason: 'no run of 3 points on the edge (index $i)',
      );
    }
  });

  test('other features keep their geometry', () {
    final src = (jsonDecode(raw)['features'] as List)
        .cast<Map<String, Object?>>();
    final byIso = {
      for (final f in features)
        if ((f['properties']! as Map)['iso3'] != 'ATA')
          (f['properties']! as Map)['iso3']: jsonEncode(f['geometry']),
    };
    final rawGeoms = {
      for (final f in src)
        if (f['geometry'] != null)
          (iso3Of((f['properties']! as Map).cast<String, Object?>())):
              jsonEncode(f['geometry']),
    };
    for (final e in byIso.entries) {
      expect(e.value, rawGeoms[e.key], reason: '${e.key}');
    }
  });
}
