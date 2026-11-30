import 'clip.dart';
import 'geo_types.dart';
import 'polygon_math.dart';

/// Voronoi cells of [sites], clipped to [country]. Cell id = site id.
List<Area> voronoiAreas(List<Site> sites, Polygon country) =>
    voronoiAreasIn(sites, [country]);

/// Same as [voronoiAreas] for a country with many parts (islands).
/// Sites outside the country are dropped. Same-position sites give one cell
/// (the smallest id wins). Output is sorted by id, so input order has no effect.
// shortcut: O(n^2) half-plane clipping, use Fortune if over 1000 points.
List<Area> voronoiAreasIn(List<Site> sites, List<Polygon> country) {
  final seen = <Pt>{};
  final uniq = [...sites]..sort((a, b) => a.id.compareTo(b.id));
  uniq.retainWhere(
    (s) => country.any((p) => pointInPolygon(s.pos, p)) && seen.add(s.pos),
  );
  if (uniq.isEmpty) return const [];

  var x0 = double.infinity, y0 = double.infinity;
  var x1 = double.negativeInfinity, y1 = double.negativeInfinity;
  for (final p in country.expand((c) => c.outer)) {
    if (p.x < x0) x0 = p.x;
    if (p.y < y0) y0 = p.y;
    if (p.x > x1) x1 = p.x;
    if (p.y > y1) y1 = p.y;
  }
  final pad = (x1 - x0) + (y1 - y0) + 1;
  final Ring box = [
    Pt(x0 - pad, y0 - pad),
    Pt(x1 + pad, y0 - pad),
    Pt(x1 + pad, y1 + pad),
    Pt(x0 - pad, y1 + pad),
  ];

  final out = <Area>[];
  for (final s in uniq) {
    var cell = box;
    for (final t in uniq) {
      if (identical(s, t) || cell.isEmpty) continue;
      final mx = (s.pos.x + t.pos.x) / 2, my = (s.pos.y + t.pos.y) / 2;
      final dx = t.pos.x - s.pos.x, dy = t.pos.y - s.pos.y;
      // Keep the side that is closer to s.
      cell = clipHalfPlane(cell, (p) => -((p.x - mx) * dx + (p.y - my) * dy));
    }
    if (cell.length < 3) continue;
    final polys = <Polygon>[];
    for (final part in country) {
      final outers = clipRings(part.outer, cell);
      final holes = [for (var i = 0; i < outers.length; i++) <Ring>[]];
      for (final h in part.holes.expand((h) => clipRings(h, cell))) {
        // shortcut: test one hole vertex only; fine for holes that do not touch the outer ring.
        final i = outers.indexWhere((o) => pointInRing(h.first, o));
        if (i >= 0) holes[i].add(h);
      }
      for (var i = 0; i < outers.length; i++) {
        polys.add(Polygon(outer: outers[i], holes: holes[i]));
      }
    }
    if (polys.isEmpty) continue;
    out.add(
      Area(
        id: s.id,
        name: s.name.isEmpty ? s.id : s.name,
        polygons: polys,
        approximate: true,
      ),
    );
  }
  return out;
}
