import 'geo_types.dart';
import 'polygon_math.dart';

/// Sutherland-Hodgman. [subject] may be concave; [convexClip] must be convex.
/// A concave subject can give zero-width bridge edges (map hairlines).
/// Use [clipRings] for drawing.
Ring clipRing(Ring subject, Ring convexClip) {
  if (subject.length < 3 || convexClip.length < 3) return const [];
  var out = subject;
  _forEachEdge(convexClip, (side, _, _) {
    out = clipHalfPlane(out, side);
    return out.isNotEmpty;
  });
  return out.length < 3 ? const [] : out;
}

/// Same clip as [clipRing], but each cut splits the result into separate
/// rings, so there are no zero-width bridge edges.
List<Ring> clipRings(Ring subject, Ring convexClip) {
  if (subject.length < 3 || convexClip.length < 3) return const [];
  var parts = <Ring>[subject];
  _forEachEdge(convexClip, (side, dx, dy) {
    parts = [for (final r in parts) ..._cut(r, side, dx, dy)];
    return parts.isNotEmpty;
  });
  return parts.where((r) => r.length >= 3).toList();
}

/// Calls [f] with the inside test of each edge of a convex ring. Stops when
/// [f] returns false.
void _forEachEdge(
    Ring convex, bool Function(double Function(Pt), double, double) f) {
  final clip =
      ringSignedArea(convex) < 0 ? convex.reversed.toList() : convex;
  for (var i = 0; i < clip.length; i++) {
    final a = clip[i], b = clip[(i + 1) % clip.length];
    final dx = b.x - a.x, dy = b.y - a.y;
    // Keep the left side of a->b (the inside of a CCW ring).
    if (!f((p) => dx * (p.y - a.y) - dy * (p.x - a.x), dx, dy)) return;
  }
}

/// Keeps the part of [ring] where [side] >= 0. [side] must be linear.
Ring clipHalfPlane(Ring ring, double Function(Pt) side) {
  final out = <Pt>[];
  for (var i = 0; i < ring.length; i++) {
    final p = ring[i], q = ring[(i + 1) % ring.length];
    final sp = side(p), sq = side(q);
    if (sp >= 0) out.add(p);
    if ((sp >= 0) != (sq >= 0)) {
      final t = sp / (sp - sq);
      out.add(Pt(p.x + (q.x - p.x) * t, p.y + (q.y - p.y) * t));
    }
  }
  return out;
}

/// Half-plane cut of a simple ring into separate rings. The crossings on the
/// cut line (direction dx, dy) are sorted. Each pair (0-1, 2-3, ...) bounds
/// one inside span. Each exit point then joins the entry point of its span.
List<Ring> _cut(Ring ring, double Function(Pt) side, double dx, double dy) {
  final n = ring.length;
  final s = [for (final p in ring) side(p)];
  final out = <Pt>[];
  final cross = <int>[];
  final enters = <int>{};
  for (var i = 0; i < n; i++) {
    final p = ring[i], q = ring[(i + 1) % n];
    final sp = s[i], sq = s[(i + 1) % n];
    if (sp >= 0) out.add(p);
    if ((sp >= 0) != (sq >= 0)) {
      if (sq >= 0) enters.add(out.length);
      cross.add(out.length);
      final t = sp / (sp - sq);
      out.add(Pt(p.x + (q.x - p.x) * t, p.y + (q.y - p.y) * t));
    }
  }
  if (cross.isEmpty) return out.length == n ? [ring] : const [];
  if (cross.length == 2) return [out];

  double t(int k) => out[k].x * dx + out[k].y * dy;
  final sorted = [...cross]..sort((a, b) => t(a).compareTo(t(b)));
  final jump = <int, int>{}; // exit index -> entry index
  for (var k = 0; k + 1 < sorted.length; k += 2) {
    final a = sorted[k], b = sorted[k + 1];
    final ea = enters.contains(a), eb = enters.contains(b);
    // shortcut: a vertex exactly on the cut line can break the pairing; keep
    // the bridged ring then (correct area, maybe a hairline).
    if (ea == eb) return [out];
    if (ea) {
      jump[b] = a;
    } else {
      jump[a] = b;
    }
  }
  final used = <int>{};
  final rings = <Ring>[];
  for (final start in enters) {
    if (used.contains(start)) continue;
    final r = <Pt>[];
    for (var k = start; used.add(k);) {
      r.add(out[k]);
      k = jump[k] ?? (k + 1) % out.length;
    }
    rings.add(r);
  }
  return rings;
}
