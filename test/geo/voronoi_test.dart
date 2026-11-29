import 'package:flutter_test/flutter_test.dart';
import 'package:summit_tracker/geo/geo.dart';

import 'geo_fixtures.dart';

double _sumErr(Polygon country, List<Area> cells) =>
    (totalArea(cells) - polygonArea(country)).abs() / polygonArea(country);

bool _inCell(Area c, Pt p) => c.polygons.any((g) => pointInPolygon(p, g));

void main() {
  group('voronoiAreas edge cases', () {
    test('1 site: the cell is the whole country', () {
      final a = voronoiAreas(const [Site('BRN-VOR-1', Pt(3, 3))], square);
      expect(a, hasLength(1));
      expect(a.single.id, 'BRN-VOR-1');
      expect(totalArea(a), closeTo(100, 1e-6));
    });
    test('2 sites split on the bisector', () {
      final a = voronoiAreas(
          const [Site('A', Pt(2, 5)), Site('B', Pt(8, 5))], square);
      expect(a, hasLength(2));
      for (final c in a) {
        expect(totalArea([c]), closeTo(50, 1e-6));
      }
    });
    test('collinear sites give strips', () {
      final a = voronoiAreas(const [
        Site('A', Pt(1, 5)), Site('B', Pt(5, 5)), Site('C', Pt(9, 5)),
      ], square);
      expect(a, hasLength(3));
      expect(_sumErr(square, a), lessThan(0.005));
    });
    test('duplicate positions give one cell', () {
      final a = voronoiAreas(const [
        Site('A', Pt(2, 5)), Site('A2', Pt(2, 5)), Site('B', Pt(8, 5)),
      ], square);
      expect(a, hasLength(2));
      expect(_sumErr(square, a), lessThan(0.005));
    });
    test('no sites gives no cells', () {
      expect(voronoiAreas(const [], square), isEmpty);
    });
    test('cells are marked approximate', () {
      final a = voronoiAreas(const [Site('A', Pt(3, 3))], square);
      expect(a.single.approximate, isTrue);
    });
  });

  group('voronoiAreas on the concave fixture', () {
    final cells = voronoiAreas(lSites, lShape);

    test('area sum is within 0.5% of the country', () {
      expect(_sumErr(lShape, cells), lessThan(0.005));
    });
    test('cells stay inside the country (nothing in the notch)', () {
      for (final p in grid(10)) {
        if (cells.any((c) => _inCell(c, p))) {
          expect(pointInPolygon(p, lShape), isTrue, reason: 'point $p');
        }
      }
    });
    test('every country point is in exactly one cell', () {
      for (final p in grid(10)) {
        if (!pointInPolygon(p, lShape)) continue;
        expect(cells.where((c) => _inCell(c, p)).length, 1, reason: 'point $p');
      }
    });
    test('each site is in its own cell', () {
      for (final s in lSites) {
        final c = cells.firstWhere((c) => c.id == s.id);
        expect(_inCell(c, s.pos), isTrue);
      }
    });
  });

  group('ID stability', () {
    Map<String, double> byId(List<Area> a) =>
        {for (final c in a) c.id: totalArea([c])};

    test('same input gives same IDs and areas', () {
      expect(byId(voronoiAreas(lSites, lShape)),
          byId(voronoiAreas(lSites, lShape)));
    });
    test('shuffled input gives same IDs and areas', () {
      final m1 = byId(voronoiAreas(lSites, lShape));
      final m2 = byId(voronoiAreas(lSites.reversed.toList(), lShape));
      expect(m2.keys.toSet(), m1.keys.toSet());
      for (final k in m1.keys) {
        expect(m2[k], closeTo(m1[k]!, 1e-6));
      }
    });
    test('an added site keeps the old IDs', () {
      final old = byId(voronoiAreas(lSites, lShape)).keys.toSet();
      final more = byId(voronoiAreas(
          [...lSites, const Site('BRN-VOR-9', Pt(1, 5))], lShape));
      expect(more.keys.toSet().containsAll(old), isTrue);
      expect(more.keys, contains('BRN-VOR-9'));
    });
  });

  group('area IDs', () {
    test('shape ID format', () {
      expect(shapeAreaId('MYS', 'abc123'), 'MYS-ADM2-abc123');
    });
    test('voronoi ID format', () {
      expect(voronoiSiteId('BRN', 1820906), 'BRN-VOR-1820906');
    });
    test('hashed ID is stable and ignores tiny centroid noise', () {
      final a = areaId('MYS', 'Kuching', const Pt(110.3412, 1.5533));
      expect(a, areaId('MYS', 'Kuching', const Pt(110.3412, 1.5533)));
      expect(a, areaId('MYS', 'Kuching', const Pt(110.34121, 1.55331)));
      expect(a, isNot(areaId('MYS', 'Miri', const Pt(110.3412, 1.5533))));
      expect(a, startsWith('MYS-'));
    });
  });
}
