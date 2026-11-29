import 'dart:math' as math;

import 'geo_types.dart';
import 'polygon_math.dart';
import 'voronoi.dart';

/// Rough areas (D7) with natural inland borders. Edges on the country outline
/// stay exactly on the outline. Edges between two cells become smooth, wavy
/// lines. Same input gives the same output (no random state).
///
/// Method: every point moves by one smooth function D(p) = p + disp(p).
/// disp is 0 on the outline and at each site, and its Lipschitz constant is
/// below 1, so D is one-to-one: cells cannot cross or overlap, and each site
/// stays in its own cell. Each shared edge is cut into the same points from
/// both sides, so both neighbours get the same wavy line (no gaps).
List<Area> naturalAreasIn(List<Site> sites, List<Polygon> country) {
  final cells = voronoiAreasIn(sites, country);
  if (cells.length < 2) return cells;

  final ids = {for (final c in cells) c.id};
  final sitePts = [for (final s in sites) if (ids.contains(s.id)) s.pos];
  final outline = [
    for (final p in country) ...[p.outer, ...p.holes],
  ];
  final countryArea = country.fold(0.0, (s, p) => s + polygonArea(p));
  final h = math.sqrt(countryArea / cells.length); // mean site spacing
  final eps = h * 1e-7;
  final step = h / 12;

  // One object per vertex position, so shared edges cut the same way.
  final snap = <(int, int), Pt>{};
  Pt canon(Pt p) {
    final kx = (p.x / eps).round(), ky = (p.y / eps).round();
    for (var i = -1; i <= 1; i++) {
      for (var j = -1; j <= 1; j++) {
        final q = snap[(kx + i, ky + j)];
        if (q != null && (q.x - p.x).abs() <= eps && (q.y - p.y).abs() <= eps) {
          return q;
        }
      }
    }
    return snap[(kx, ky)] = p;
  }

  double outlineDist(Pt p) {
    var best = double.infinity;
    for (final r in outline) {
      for (var i = 0, j = r.length - 1; i < r.length; j = i++) {
        final d = _segDist2(p, r[j], r[i]);
        if (d < best) best = d;
      }
    }
    return math.sqrt(best);
  }

  final warped = <Pt, Pt>{};
  Pt warp(Pt p) => warped[p] ??= () {
        final dO = outlineDist(p);
        if (dO <= eps) return p; // outline points never move
        var dS = double.infinity;
        for (final s in sitePts) {
          final d = (s.x - p.x) * (s.x - p.x) + (s.y - p.y) * (s.y - p.y);
          if (d < dS) dS = d;
        }
        return _displace(p, math.min(dO, math.sqrt(dS)), h);
      }();

  Ring wavy(Ring ring) {
    final r = <Pt>[];
    for (final p in ring.map(canon)) {
      if (r.isEmpty || !identical(r.last, p)) r.add(p);
    }
    while (r.length > 1 && identical(r.first, r.last)) {
      r.removeLast();
    }
    final out = <Pt>[];
    for (var i = 0; i < r.length; i++) {
      final a = r[i], b = r[(i + 1) % r.length];
      out.add(warp(a));
      final mid = Pt((a.x + b.x) / 2, (a.y + b.y) / 2);
      if (outlineDist(mid) <= eps) continue; // coast or border edge: keep
      out.addAll(_inner(a, b, step).map(warp));
    }
    return out;
  }

  return [
    for (final c in cells)
      Area(
        id: c.id,
        name: c.name,
        approximate: true,
        polygons: [
          for (final p in c.polygons)
            Polygon(outer: wavy(p.outer), holes: p.holes.map(wavy).toList()),
        ],
      ),
  ];
}

/// Points strictly between [a] and [b], in a->b order. The cut points come
/// from the sorted pair, so b->a gives the same points in reverse order.
List<Pt> _inner(Pt a, Pt b, double step) {
  final flip = a.x > b.x || (a.x == b.x && a.y > b.y);
  final (p, q) = flip ? (b, a) : (a, b);
  final len = math.sqrt((q.x - p.x) * (q.x - p.x) + (q.y - p.y) * (q.y - p.y));
  final n = math.min(64, (len / step).ceil() + 1);
  final pts = [
    for (var i = 1; i < n; i++)
      Pt(p.x + (q.x - p.x) * i / n, p.y + (q.y - p.y) * i / n),
  ];
  return flip ? pts.reversed.toList() : pts;
}

double _segDist2(Pt p, Pt a, Pt b) {
  final dx = b.x - a.x, dy = b.y - a.y, l = dx * dx + dy * dy;
  final t = l == 0
      ? 0.0
      : (((p.x - a.x) * dx + (p.y - a.y) * dy) / l).clamp(0.0, 1.0);
  final ex = a.x + t * dx - p.x, ey = a.y + t * dy - p.y;
  return ex * ex + ey * ey;
}

// Octaves: frequency (waves per site spacing h) and gain. Each octave term is
// gain * min(m, half wavelength) * V, with |V| <= sqrt2 and Lip(V) <= sqrt2 *
// 2 pi f, so its Lipschitz constant is <= gain * sqrt2 * (1 + pi). The sum of
// gains must stay below 1 / (sqrt2 * (1 + pi)) = 0.17.
const _freq = [0.8, 2.0, 5.0];
const _gain = [0.085, 0.045, 0.02];
const _lipLimit = 0.15 * 1.41421356 * (1 + math.pi); // 0.88 < 1

/// Fixed wave directions and phases (golden angle), 4 waves per octave:
/// 2 for the x shift, 2 for the y shift.
final _waves = [
  for (var w = 0; w < 4 * _freq.length; w++)
    (
      math.cos(w * 2.399963 + 0.7),
      math.sin(w * 2.399963 + 0.7),
      (w * 0.618034 % 1) * 2 * math.pi,
    ),
];

/// [m] = distance to the nearest site or outline point (Lipschitz 1, 0 at
/// both), so the shift is 0 at sites and on the outline.
Pt _displace(Pt p, double m, double h) {
  assert(_gain.fold(0.0, (s, g) => s + g) <= 0.15 && _lipLimit < 1);
  var dx = 0.0, dy = 0.0;
  for (var o = 0; o < _freq.length; o++) {
    final f = _freq[o] / h;
    final amp = _gain[o] * math.min(m, 0.5 / f);
    double wave(int w) {
      final (ux, uy, ph) = _waves[4 * o + w];
      return math.sin(2 * math.pi * f * (ux * p.x + uy * p.y) + ph);
    }

    dx += amp * (wave(0) + wave(1)) / 2;
    dy += amp * (wave(2) + wave(3)) / 2;
  }
  return Pt(p.x + dx, p.y + dy);
}
