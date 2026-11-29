import 'package:flutter_test/flutter_test.dart';
import 'package:summit_tracker/geo/geo.dart';

import 'geo_fixtures.dart';

void main() {
  group('polygonArea', () {
    test('square', () => expect(polygonArea(square), closeTo(100, 1e-9)));
    test('triangle', () {
      final t = Polygon(outer: const [Pt(0, 0), Pt(4, 0), Pt(0, 3)]);
      expect(polygonArea(t), closeTo(6, 1e-9));
    });
    test('winding order does not change the area', () {
      final cw = Polygon(outer: square.outer.reversed.toList());
      expect(polygonArea(cw), closeTo(100, 1e-9));
    });
    test('ring with hole', () {
      final p = Polygon(outer: rect(0, 0, 10, 10), holes: [rect(2, 2, 4, 4)]);
      expect(polygonArea(p), closeTo(96, 1e-9));
    });
    test('concave L', () => expect(polygonArea(lShape), closeTo(75, 1e-9)));
  });

  group('pointInPolygon', () {
    test('inside and outside square', () {
      expect(pointInPolygon(const Pt(5, 5), square), isTrue);
      expect(pointInPolygon(const Pt(11, 5), square), isFalse);
    });
    test('concave notch is outside', () {
      expect(pointInPolygon(const Pt(8, 8), lShape), isFalse);
      expect(pointInPolygon(const Pt(2, 8), lShape), isTrue);
    });
    test('hole is outside', () {
      final p = Polygon(outer: rect(0, 0, 10, 10), holes: [rect(2, 2, 4, 4)]);
      expect(pointInPolygon(const Pt(3, 3), p), isFalse);
      expect(pointInPolygon(const Pt(6, 6), p), isTrue);
    });
  });

  group('clipRing (Sutherland-Hodgman)', () {
    test('square clipped by convex square', () {
      final r = clipRing(square.outer, rect(5, 5, 20, 20));
      expect(polygonArea(Polygon(outer: r)), closeTo(25, 1e-9));
    });
    test('no overlap gives empty ring', () {
      expect(clipRing(square.outer, rect(20, 20, 30, 30)), isEmpty);
    });
    test('clipRings splits the L across the notch, with no bridge edges', () {
      // Keeps x + y >= 12. The cut line crosses both arms of the L.
      const keep = [Pt(12, 0), Pt(30, 0), Pt(30, 30), Pt(0, 30), Pt(0, 12)];
      final bridged = clipRing(lShape.outer, keep);
      expect(polygonArea(Polygon(outer: bridged)), closeTo(9, 1e-9));
      final rings = clipRings(lShape.outer, keep);
      expect(rings, hasLength(2));
      for (final r in rings) {
        // Each piece is a clean triangle: no extra back-and-forth points.
        expect(r, hasLength(3));
        expect(polygonArea(Polygon(outer: r)), closeTo(4.5, 1e-9));
      }
      expect(clipRings(square.outer, rect(5, 5, 20, 20)), hasLength(1));
      expect(clipRings(square.outer, rect(20, 20, 30, 30)), isEmpty);
    });
  });
}
