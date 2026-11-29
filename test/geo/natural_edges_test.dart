import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:summit_tracker/geo/geo.dart';

import 'geo_fixtures.dart';

bool _inCell(Area c, Pt p) => c.polygons.any((g) => pointInPolygon(p, g));

double _segDist(Pt p, Pt a, Pt b) {
  final dx = b.x - a.x, dy = b.y - a.y, l = dx * dx + dy * dy;
  final t = l == 0
      ? 0.0
      : (((p.x - a.x) * dx + (p.y - a.y) * dy) / l).clamp(0.0, 1.0);
  return math.sqrt(math.pow(a.x + t * dx - p.x, 2) + math.pow(a.y + t * dy - p.y, 2));
}

double _ringDist(Pt p, Ring r) {
  var best = double.infinity;
  for (var i = 0, j = r.length - 1; i < r.length; j = i++) {
    best = math.min(best, _segDist(p, r[j], r[i]));
  }
  return best;
}

Iterable<Ring> _rings(List<Area> a) =>
    a.expand((c) => c.polygons).expand((p) => [p.outer, ...p.holes]);

/// 40 sites on the concave L shape, from a fixed seed.
final _manySites = () {
  final rnd = math.Random(7);
  final out = <Site>[];
  while (out.length < 40) {
    final p = Pt(rnd.nextDouble() * 10, rnd.nextDouble() * 10);
    if (pointInPolygon(p, lShape)) out.add(Site('BRN-VOR-${out.length}', p));
  }
  return out;
}();

void main() {
  for (final (name, sites) in [('4 sites', lSites), ('40 sites', _manySites)]) {
    group('naturalAreasIn, $name on the L shape', () {
      final cells = naturalAreasIn(sites, [lShape]);
      final straight = voronoiAreasIn(sites, [lShape]);

      test('same ids as the straight cells, all approximate', () {
        expect(cells.map((c) => c.id), straight.map((c) => c.id));
        expect(cells.every((c) => c.approximate), isTrue);
      });
      test('area sum is within 1% of the country', () {
        final err = (totalArea(cells) - 75).abs() / 75;
        expect(err, lessThan(0.01));
      });
      test('2000 random points: each country point in exactly one cell', () {
        final rnd = math.Random(42);
        for (var i = 0; i < 2000; i++) {
          final p = Pt(rnd.nextDouble() * 10, rnd.nextDouble() * 10);
          final hits = cells.where((c) => _inCell(c, p)).length;
          expect(hits, pointInPolygon(p, lShape) ? 1 : 0, reason: 'point $p');
        }
      });
      test('each site is in its own cell', () {
        for (final s in sites) {
          final c = cells.firstWhere((c) => c.id == s.id);
          expect(_inCell(c, s.pos), isTrue, reason: s.id);
        }
      });
      test('same input twice gives equal output', () {
        final again = naturalAreasIn(sites, [lShape]);
        expect(_rings(again).toList(), _rings(cells).toList());
      });
      test('shuffled input gives the same output', () {
        final shuffled = [...sites]..shuffle(math.Random(3));
        expect(_rings(naturalAreasIn(shuffled, [lShape])).toList(),
            _rings(cells).toList());
      });
      test('outline vertices are unchanged', () {
        final before = {
          for (final r in _rings(straight))
            for (final p in r)
              if (_ringDist(p, lShape.outer) < 1e-9) p,
        };
        final after = {
          for (final r in _rings(cells))
            for (final p in r)
              if (_ringDist(p, lShape.outer) < 1e-9) p,
        };
        bool near(Pt p, Set<Pt> s) => s.any(
            (q) => (q.x - p.x).abs() < 1e-9 && (q.y - p.y).abs() < 1e-9);
        // Outline corners stay exact; cut points merge within 1e-9.
        for (final p in lShape.outer) {
          expect(after.contains(p), isTrue, reason: '$p');
        }
        for (final p in before) {
          expect(near(p, after), isTrue, reason: 'lost $p');
        }
        for (final p in after) {
          expect(near(p, before), isTrue, reason: 'new $p');
        }
      });
      test('each inland segment is shared, reversed, by one other cell', () {
        final seg = <(Pt, Pt), String>{};
        for (final c in cells) {
          for (final r in c.polygons.expand((p) => [p.outer, ...p.holes])) {
            for (var i = 0; i < r.length; i++) {
              seg[(r[i], r[(i + 1) % r.length])] = c.id;
            }
          }
        }
        for (final MapEntry(key: (a, b), value: id) in seg.entries) {
          final mid = Pt((a.x + b.x) / 2, (a.y + b.y) / 2);
          if (_ringDist(mid, lShape.outer) < 1e-9) continue;
          final other = seg[(b, a)];
          expect(other, isNotNull, reason: 'gap at $a-$b');
          expect(other, isNot(id));
        }
      });
      test('inland edges are not straight', () {
        // Largest distance of a wavy vertex to the straight cell borders.
        final lines = _rings(straight).toList();
        var maxDev = 0.0;
        for (final r in _rings(cells)) {
          for (final p in r) {
            final d = lines.fold(double.infinity,
                (m, l) => math.min(m, _ringDist(p, l)));
            maxDev = math.max(maxDev, d);
          }
        }
        final h = math.sqrt(75 / sites.length);
        expect(maxDev, greaterThan(0.01 * h));
        expect(maxDev, lessThan(0.15 * h));
      });
    });
  }

  test('1 site: the cell is the whole country, unchanged', () {
    final a = naturalAreasIn(const [Site('A', Pt(3, 3))], [square]);
    expect(a.single.polygons.single.outer, square.outer);
  });
}
