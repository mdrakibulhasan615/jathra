// T-004 Part C: area shapes must tile the Natural Earth 50m country polygon.
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:summit_tracker/geo/geo.dart';
import 'package:summit_tracker/app/map/country_layer.dart' show iso3Of;

import 'geo_fixtures.dart';

const _eps = 1e-7;
// Large countries (IDN) need more than the 30 s default per test.
const _slow = Timeout(Duration(minutes: 5));

AreaSet _load(String prefix) {
  final files =
      Directory('assets/geo')
          .listSync()
          .whereType<File>()
          .where(
            (f) => RegExp(
              '^$prefix'
              r'\.v\d+\.json\.gz$',
            ).hasMatch(f.uri.pathSegments.last),
          )
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));
  return decodeAreas(files.last.readAsBytesSync()); // newest version
}

Ring _ring(List<dynamic> c) {
  final r = [
    for (final p in c) Pt((p[0] as num).toDouble(), (p[1] as num).toDouble()),
  ];
  if (r.length > 1 && r.first == r.last) r.removeLast();
  return r;
}

List<Polygon> _country(String iso3) {
  final j = jsonDecode(
    File('assets/m0/ne_50m_admin_0_countries.geojson').readAsStringSync(),
  ) as Map<String, dynamic>;
  final out = <Polygon>[];
  for (final f in j['features'] as List) {
    if (iso3Of((f['properties'] as Map).cast<String, Object?>()) != iso3) {
      continue;
    }
    final g = f['geometry'] as Map<String, dynamic>;
    final polys = g['type'] == 'Polygon'
        ? [g['coordinates']]
        : g['coordinates'] as List;
    for (final p in polys) {
      final rings = (p as List).map((r) => _ring(r as List)).toList();
      out.add(Polygon(outer: rings.first, holes: rings.skip(1).toList()));
    }
  }
  return out;
}

double _segDist(Pt p, Pt s, Pt e) {
  final dx = e.x - s.x, dy = e.y - s.y, l = dx * dx + dy * dy;
  final t = l == 0
      ? 0.0
      : (((p.x - s.x) * dx + (p.y - s.y) * dy) / l).clamp(0.0, 1.0);
  return sqrt(pow(s.x + t * dx - p.x, 2) + pow(s.y + t * dy - p.y, 2));
}

double _edgeDist(Pt p, Iterable<Polygon> polys) {
  var best = double.infinity;
  for (final r in polys.expand((g) => [g.outer, ...g.holes])) {
    for (var i = 0; i < r.length; i++) {
      best = min(best, _segDist(p, r[i], r[(i + 1) % r.length]));
    }
  }
  return best;
}

bool _inCountry(Pt p, List<Polygon> c) => c.any((g) => pointInPolygon(p, g));

List<String> _ids(String f) =>
    File('test/fixtures/geo/$f')
        .readAsLinesSync()
        .where((l) => l.isNotEmpty)
        .toList();

void main() {
  // MYS/BRN have frozen id fixtures. Other countries come from the manifest (T-053).
  final cases = <String, ({String prefix, String? fixture, int? count, bool approx})>{
    'MYS': (
      prefix: 'MYS_adm2',
      fixture: 'mys_ids_v20261102.txt',
      count: 159,
      approx: false,
    ),
    'BRN': (
      prefix: 'BRN_vor',
      fixture: 'brn_ids_v20261102.txt',
      count: 297,
      approx: true,
    ),
    for (final m in manifestCountries())
      if (m['iso3'] != 'MYS' && m['iso3'] != 'BRN')
        m['iso3'] as String: (
          prefix: (m['file'] as String).split('.').first,
          fixture: null,
          count: null,
          approx: (m['file'] as String).contains('_vor.'),
        ),
  };

  test('manifest has a country besides MYS and BRN to check', () {
    expect(cases.length, greaterThan(2));
  });

  for (final e in cases.entries) {
    final iso = e.key, c = e.value;
    group('$iso areas tile the 50m country polygon', () {
      final set = _load(c.prefix);
      final country = _country(iso);
      // Missed islands (extra) lie outside the 50m polygon on purpose (developer, Part C).
      final all = [
        for (final a in set.areas)
          for (final (i, g) in a.polygons.indexed)
            if (!a.extraPolygons.contains(i)) g,
      ];
      final extra = [
        for (final a in set.areas)
          for (final i in a.extraPolygons) a.polygons[i],
      ];

      test('country polygon found', () => expect(country, isNotEmpty));

      test('total area equals the country area within 0.1%', () {
        final ca = country.fold(0.0, (s, p) => s + polygonArea(p));
        final aa = all.fold(0.0, (s, p) => s + polygonArea(p));
        expect(
          (aa - ca).abs() / ca,
          lessThan(0.001),
          reason: 'areas $aa, country $ca',
        );
        final ea = extra.fold(0.0, (s, p) => s + polygonArea(p));
        // ignore: avoid_print
        print(
          '$iso: ${((aa - ca) / ca * 1e6).round()} ppm, '
          '${extra.length} extra parts, ${ea.toStringAsFixed(5)} deg2',
        );
      });

      test('no area vertex lies outside the country', () {
        var bad = 0;
        for (final g in all) {
          for (final r in [g.outer, ...g.holes]) {
            for (final p in r) {
              if (!_inCountry(p, country) && _edgeDist(p, country) > _eps) {
                bad++;
              }
            }
          }
        }
        expect(bad, 0, reason: '$bad vertices outside the country');
      }, timeout: _slow);

      test('extra parts do not overlap the country', () {
        var bad = 0;
        for (final g in extra) {
          final c = g.outer.fold(Pt(0, 0), (s, p) => Pt(s.x + p.x, s.y + p.y));
          final mid = Pt(c.x / g.outer.length, c.y / g.outer.length);
          for (final p in [...g.outer, mid]) {
            if (_inCountry(p, country) && _edgeDist(p, country) > _eps) bad++;
          }
        }
        expect(bad, 0, reason: '$bad extra points inside the country');
      }, timeout: _slow);

      test('3000 sample points each lie in exactly one area', () {
        final pts = country.expand((g) => g.outer).toList();
        final minX = pts.map((p) => p.x).reduce(min),
            maxX = pts.map((p) => p.x).reduce(max);
        final minY = pts.map((p) => p.y).reduce(min),
            maxY = pts.map((p) => p.y).reduce(max);
        final rnd = Random(42);
        var n = 0, none = 0, multi = 0;
        while (n < 3000) {
          final p = Pt(
            minX + rnd.nextDouble() * (maxX - minX),
            minY + rnd.nextDouble() * (maxY - minY),
          );
          if (!_inCountry(p, country)) continue;
          n++;
          final hits = set.areas
              .where((a) => a.polygons.any((g) => pointInPolygon(p, g)))
              .length;
          if (hits == 1) continue;
          if (_edgeDist(p, all) < _eps) continue; // on a border: skip
          hits == 0 ? none++ : multi++;
        }
        expect([none, multi], [0, 0], reason: 'in none: $none, in 2+: $multi');
      }, timeout: _slow);

      if (c.fixture != null) {
        test('same id set and count as the previous asset', () {
          final ids = set.areas.map((a) => a.id).toList()..sort();
          expect(set.areas.length, c.count);
          expect(ids, (_ids(c.fixture!)..sort()));
        });
      }

      test('no empty area, valid rings, approximate flag', () {
        for (final a in set.areas) {
          expect(a.polygons, isNotEmpty, reason: a.id);
          expect(a.approximate, c.approx, reason: a.id);
          for (final g in a.polygons) {
            expect(polygonArea(g), greaterThan(0), reason: a.id);
            for (final r in [g.outer, ...g.holes]) {
              expect(r.length, greaterThanOrEqualTo(3), reason: a.id);
              expect(
                r.first == r.last,
                isFalse,
                reason: '${a.id} closing point',
              );
            }
          }
        }
      });
    });
  }
}
