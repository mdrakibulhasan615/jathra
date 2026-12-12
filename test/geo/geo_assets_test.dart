import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:summit_tracker/geo/geo.dart';
import 'package:summit_tracker/app/map/country_layer.dart' show iso3Of;

import 'geo_fixtures.dart';

File _asset(String pattern) =>
    Directory('assets/geo')
        .listSync()
        .whereType<File>()
        .lastWhere((f) => RegExp(pattern).hasMatch(f.uri.pathSegments.last));

final _sources = jsonDecode(
  File('assets/geo/SOURCES.json').readAsStringSync(),
) as Map<String, dynamic>;

/// 0 inside the area, else the planar distance (degrees) to its nearest edge.
double _distance(Pt p, Area a) {
  if (a.polygons.any((g) => pointInPolygon(p, g))) return 0;
  var best = double.infinity;
  for (final r in a.polygons.expand((g) => [g.outer, ...g.holes])) {
    for (var i = 0; i < r.length; i++) {
      final s = r[i], e = r[(i + 1) % r.length];
      final dx = e.x - s.x, dy = e.y - s.y, l = dx * dx + dy * dy;
      final t = l == 0
          ? 0.0
          : (((p.x - s.x) * dx + (p.y - s.y) * dy) / l).clamp(0.0, 1.0);
      best = min(
        best,
        sqrt(pow(s.x + t * dx - p.x, 2) + pow(s.y + t * dy - p.y, 2)),
      );
    }
  }
  return best;
}

List<Polygon> _neCountry(String iso3) {
  final j = jsonDecode(
    File('assets/m0/ne_50m_admin_0_countries.geojson').readAsStringSync(),
  ) as Map<String, dynamic>;
  Ring ring(List c) {
    final r = [
      for (final p in c) Pt((p[0] as num).toDouble(), (p[1] as num).toDouble()),
    ];
    if (r.length > 1 && r.first == r.last) r.removeLast();
    return r;
  }

  return [
    for (final f in j['features'] as List)
      if (iso3Of((f['properties'] as Map).cast<String, Object?>()) == iso3)
        for (final p
            in f['geometry']['type'] == 'Polygon'
                ? [f['geometry']['coordinates']]
                : f['geometry']['coordinates'] as List)
          Polygon(
            outer: ring((p as List).first as List),
            holes: [for (final h in p.skip(1)) ring(h as List)],
          ),
  ];
}

void main() {
  group('MYS ADM2 asset', () {
    final file = _asset(r'^MYS_adm2\.v\d+\.json\.gz$');
    final bytes = file.readAsBytesSync();

    test('decode load time (desktop, budget 500 ms on S24+)', () {
      decodeAreas(bytes); // warm up the JIT
      final sw = Stopwatch()..start();
      final set = decodeAreas(bytes);
      sw.stop();
      // ignore: avoid_print
      print(
        'MYS decode: ${sw.elapsedMilliseconds} ms, ${bytes.length} bytes, '
        '${set.areas.length} areas',
      );
      expect(sw.elapsedMilliseconds, lessThan(500));
    });

    test('district count matches the source file and IDs are unique', () {
      final set = decodeAreas(bytes);
      final src = _sources[file.uri.pathSegments.last] as Map<String, dynamic>;
      expect(set.areas.length, src['featureCount']);
      expect(set.areas.map((a) => a.id).toSet(), hasLength(set.areas.length));
      expect(set.areas.every((a) => a.id.startsWith('MYS-H-')), isTrue);
      expect(set.licence, contains('Attribution 3.0'));
    });

    test('Kuala Lumpur sits in one area', () {
      final set = decodeAreas(bytes);
      const kl = Pt(101.6869, 3.1390);
      final hits = set.areas
          .where((a) => a.polygons.any((p) => pointInPolygon(kl, p)))
          .toList();
      expect(hits, hasLength(1));
    });
  });

  group('manifest area assets (T-053)', () {
    final list = manifestCountries();
    Uint8List read(Map<String, dynamic> c) =>
        File('assets/geo/${c['file']}').readAsBytesSync();

    test('manifest lists MYS, BRN and a new country', () {
      final isos = list.map((c) => c['iso3']).toSet();
      expect(isos, containsAll(['MYS', 'BRN']));
      expect(isos.length, greaterThan(2));
    });

    test('ids: country prefix, stable format, unique across all files', () {
      expect(list, isNotEmpty);
      final seen = <String>{};
      for (final c in list) {
        final iso = c['iso3'] as String;
        final format = RegExp('^$iso-(H-[0-9a-f]{8}|VOR-\\d+)\$');
        final set = decodeAreas(read(c));
        for (final a in set.areas) {
          expect(format.hasMatch(a.id), isTrue, reason: a.id);
          expect(seen.add(a.id), isTrue, reason: 'duplicate ${a.id}');
          expect(a.name.trim(), isNotEmpty, reason: a.id);
        }
      }
    });

    test('parse time: IDN and the largest file under 1000 ms (desktop)', () {
      expect(list, isNotEmpty);
      final bySize = [...list]
        ..sort((a, b) => (a['size'] as int).compareTo(b['size'] as int));
      final targets = {
        bySize.last['iso3']: bySize.last,
        for (final c in list.where((c) => c['iso3'] == 'IDN')) 'IDN': c,
      };
      for (final c in targets.values) {
        final bytes = read(c);
        decodeAreas(bytes); // warm up the JIT
        final sw = Stopwatch()..start();
        final set = decodeAreas(bytes);
        sw.stop();
        // ignore: avoid_print
        print(
          '${c['iso3']} decode: ${sw.elapsedMilliseconds} ms, '
          '${bytes.length} bytes gz, ${set.areas.length} areas',
        );
        expect(sw.elapsedMilliseconds, lessThan(1000), reason: '${c['iso3']}');
      }
    });
  });

  group('BRN Voronoi asset', () {
    final cells = decodeAreas(
      _asset(r'^BRN_vor\.v\d+\.json\.gz$').readAsBytesSync(),
    );
    // T-004 Part C: the mask is the Natural Earth 50m BRN polygon (the shape the map draws).
    final outline = AreaSet(
      source: 'ne',
      version: '50m',
      licence: 'PD',
      areas: [Area(id: 'BRN', name: 'Brunei', polygons: _neCountry('BRN'))],
    );

    test('Bandar Seri Begawan maps to its own cell', () {
      // GeoNames 1820906. The coarse outline puts the real point just
      // outside the country, so check its nearest cell (inside = 0 distance).
      const bsb = Pt(114.94006, 4.89035);
      final id = voronoiSiteId('BRN', 1820906);
      expect(cells.resolve(id)?.approximate, isTrue);
      final nearest = cells.areas.reduce(
        (a, b) => _distance(bsb, a) <= _distance(bsb, b) ? a : b,
      );
      expect(nearest.id, id);
      expect(_distance(bsb, nearest), lessThan(0.01)); // about 1 km
    });

    test('cell area sum is within 1% of the country', () {
      final country = totalArea(outline.areas);
      final err = (totalArea(cells.areas) - country).abs() / country;
      expect(err, lessThan(0.01));
    });

    final country = outline.areas.expand((a) => a.polygons).toList();
    bool inCountry(Pt p) => country.any((g) => pointInPolygon(p, g));

    test('2000 random points: each country point in exactly one cell', () {
      final rnd = Random(42);
      final pts = country.expand((g) => g.outer);
      final x0 = pts.map((p) => p.x).reduce(min),
          x1 = pts.map((p) => p.x).reduce(max);
      final y0 = pts.map((p) => p.y).reduce(min),
          y1 = pts.map((p) => p.y).reduce(max);
      var inside = 0;
      for (var i = 0; i < 2000; i++) {
        final p = Pt(
          x0 + rnd.nextDouble() * (x1 - x0),
          y0 + rnd.nextDouble() * (y1 - y0),
        );
        final hits = cells.areas
            .where((c) => c.polygons.any((g) => pointInPolygon(p, g)))
            .length;
        final want = inCountry(p) ? 1 : 0;
        inside += want;
        expect(hits, want, reason: 'point $p');
      }
      expect(inside, greaterThan(500));
    });

    test('each site inside the outline is in its own cell', () {
      final rows =
          (jsonDecode(File('assets/geo/BRN_sites.json').readAsStringSync())
                  as Map)['sites']
              as List;
      var checked = 0;
      for (final r in rows) {
        final pos = Pt((r[2] as num).toDouble(), (r[3] as num).toDouble());
        final cell = cells.resolve(voronoiSiteId('BRN', r[0] as int));
        if (cell == null || !inCountry(pos)) continue; // dropped or moved
        checked++;
        expect(
          cell.polygons.any((g) => pointInPolygon(pos, g)),
          isTrue,
          reason: cell.id,
        );
      }
      // 300 sites - 31 moved inside the coarser 50m outline - 3 dropped = 266.
      expect(checked, greaterThan(260));
    });

    test('coast and border vertices lie on the outline', () {
      // Every outline vertex is used by some cell, unchanged.
      final used = {
        for (final c in cells.areas)
          for (final g in c.polygons)
            for (final p in [...g.outer, ...g.holes.expand((h) => h)]) p,
      };
      for (final p in country.expand(
        (g) => [...g.outer, ...g.holes.expand((h) => h)],
      )) {
        expect(
          used.contains(p),
          isTrue,
          reason: 'outline point $p not in cells',
        );
      }
    });

    test('asset sha256 is recorded', () {
      final f = _asset(r'^BRN_vor\.v\d+\.json\.gz$');
      final src = _sources[f.uri.pathSegments.last] as Map<String, dynamic>;
      expect(src['assetSha256'], matches(RegExp(r'^[0-9a-f]{64}$')));
    });

    test('asset is under 200 KB', () {
      expect(
        _asset(r'^BRN_vor\.v\d+\.json\.gz$').lengthSync(),
        lessThan(200 * 1024),
      );
    });
  });
}
