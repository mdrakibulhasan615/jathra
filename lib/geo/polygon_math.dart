import 'geo_types.dart';

/// Signed area (shoelace). Positive for counter-clockwise rings.
double ringSignedArea(Ring r) {
  var s = 0.0;
  for (var i = 0, j = r.length - 1; i < r.length; j = i++) {
    s += r[j].x * r[i].y - r[i].x * r[j].y;
  }
  return s / 2;
}

/// Outer area minus hole areas. Winding order does not matter.
double polygonArea(Polygon p) =>
    ringSignedArea(p.outer).abs() -
    p.holes.fold(0.0, (s, h) => s + ringSignedArea(h).abs());

/// Even-odd ray cast.
bool pointInRing(Pt p, Ring r) {
  var inside = false;
  for (var i = 0, j = r.length - 1; i < r.length; j = i++) {
    final a = r[i], b = r[j];
    if ((a.y > p.y) != (b.y > p.y) &&
        p.x < (b.x - a.x) * (p.y - a.y) / (b.y - a.y) + a.x) {
      inside = !inside;
    }
  }
  return inside;
}

bool pointInPolygon(Pt p, Polygon poly) =>
    pointInRing(p, poly.outer) && !poly.holes.any((h) => pointInRing(p, h));
