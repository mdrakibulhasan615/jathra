import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../tokens/motion.dart';

/// Takes a picture of the app. Tests inject a fake: `toImage` can hang there.
typedef ShatterCapture = Future<ui.Image> Function(
    RenderRepaintBoundary boundary, double pixelRatio);

/// What a painter gets. [progress] runs 0..1 linear; the painter shapes it.
class ShatterPaintArgs {
  const ShatterPaintArgs(this.image, this.origin, this.progress, this.lite,
      {this.seed = 15, this.keep, this.toDark = false});
  final ui.Image image;
  final Offset origin;
  final Animation<double> progress;
  final bool lite;

  /// Random seed for the split. The widget picks a new one for each run.
  final int seed;

  /// The control that stays above the effect, in local coordinates. Null: none.
  final RRect? keep;

  /// True: the new mode is dark, so the light in the cracks is neutral black and grey.
  final bool toDark;
}

/// The one interface between widget and effect.
typedef ShatterPainterBuilder = CustomPainter Function(ShatterPaintArgs args);

Future<ui.Image> _defaultCapture(RenderRepaintBoundary b, double ratio) =>
    b.toImage(pixelRatio: ratio);

CustomPainter _glass(ShatterPaintArgs a) => GlassPainter(a);

/// Wraps the app. [switchTo] cracks the old screen like glass, from behind a control.
/// Place it in `MaterialApp.builder`, above the Navigator.
class ShatterTransition extends StatefulWidget {
  const ShatterTransition({
    super.key,
    required this.mode,
    required this.onModeChanged,
    required this.child,
    this.capture = _defaultCapture,
    this.painterBuilder = _glass,
    this.lite = false,
  });

  final ThemeMode mode;
  final ValueChanged<ThemeMode> onModeChanged;
  final Widget child;
  final ShatterCapture capture;
  final ShatterPainterBuilder painterBuilder;

  /// Fewer shards and a weaker glow. For weak phones.
  final bool lite;

  /// The nearest transition, or null. Rebuilds the caller when the mode changes.
  static ShatterTransitionState? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_Scope>()?.state;

  @override
  State<ShatterTransition> createState() => ShatterTransitionState();
}

class _Scope extends InheritedWidget {
  const _Scope({required this.state, required this.mode, required super.child});
  final ShatterTransitionState state;
  final ThemeMode mode;
  @override
  bool updateShouldNotify(_Scope old) => old.mode != mode;
}

class ShatterTransitionState extends State<ShatterTransition>
    with SingleTickerProviderStateMixin {
  final _key = GlobalKey();
  late final _c = AnimationController(vsync: this, duration: Motion.shatter);
  ui.Image? _image;
  int _ticket = 0;
  CustomPainter? _painter;

  ThemeMode get mode => widget.mode;
  bool get running => _image != null;

  /// Switches theme. Animates unless reduce-motion is on or the brightness stays the same.
  /// [globalPosition] is the impact point in global coordinates (the centre of the control).
  /// [keepGlobal] is the rounded rect of the control: its old picture stays above the glass.
  /// A new call cancels a running one.
  Future<void> switchTo(ThemeMode target, Offset globalPosition, {RRect? keepGlobal}) async {
    if (target == widget.mode) return;
    final ticket = ++_ticket;
    final platform = MediaQuery.platformBrightnessOf(context);
    Brightness resolve(ThemeMode m) => m == ThemeMode.system
        ? platform
        : (m == ThemeMode.dark ? Brightness.dark : Brightness.light);
    final boundary = _key.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (MediaQuery.disableAnimationsOf(context) ||
        resolve(target) == resolve(widget.mode) ||
        boundary == null) {
      _drop();
      widget.onModeChanged(target);
      return;
    }
    final origin = boundary.globalToLocal(globalPosition);
    final shift = boundary.globalToLocal(Offset.zero);
    final keep = keepGlobal?.shift(shift);
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final toDark = resolve(target) == Brightness.dark;
    ui.Image img;
    try {
      img = await widget.capture(boundary, math.min(dpr, 1.5));
    } catch (_) {
      if (mounted && ticket == _ticket) widget.onModeChanged(target);
      return;
    }
    if (!mounted || ticket != _ticket) {
      img.dispose();
      return;
    }
    _drop();
    setState(() {
      _image = img;
      _painter = widget.painterBuilder(ShatterPaintArgs(img, origin, _c, widget.lite,
          seed: DateTime.now().microsecondsSinceEpoch & 0x7fffffff, keep: keep, toDark: toDark));
    });
    widget.onModeChanged(target);
    try {
      await _c.forward(from: 0).orCancel;
    } on TickerCanceled {
      return;
    }
    if (mounted && ticket == _ticket) _drop();
  }

  void _drop() {
    _c.stop();
    final old = _image;
    if (old == null) return;
    final p = _painter;
    _image = null;
    _painter = null;
    if (mounted) setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (p is GlassPainter) p.release();
      old.dispose();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    final p = _painter;
    if (p is GlassPainter) p.release();
    _image?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final img = _image, painter = _painter;
    return _Scope(
      state: this,
      mode: widget.mode,
      child: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(key: _key, child: widget.child),
          if (img != null && painter != null)
            Positioned.fill(
              child: IgnorePointer(
                child: ExcludeSemantics(
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: painter,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// One glass piece: a convex polygon, clipped to the screen.
class Shard {
  Shard(this.pts, this.c, this.d, this.spin, this.vd, this.skip, this.radial);
  final List<Offset> pts;
  final Offset c; // centroid
  final double d; // centroid distance from the impact, 0..1 of the far corner
  final double spin; // radians, small
  final List<double> vd; // vertex distances from the impact, 0..1
  final List<bool> radial; // edge points away from the impact: a main crack
  final List<bool> skip; // edge i->i+1 lies on the screen border: no crack line
}

double polygonArea(List<Offset> p) {
  var a = 0.0;
  for (var i = 0; i < p.length; i++) {
    final q = p[(i + 1) % p.length];
    a += p[i].dx * q.dy - q.dx * p[i].dy;
  }
  return a.abs() / 2;
}

List<Offset> _clip(List<Offset> poly, Offset a, Offset b) {
  // Keep the side of the bisector of a|b that holds a.
  final m = (a + b) / 2, n = b - a;
  double side(Offset p) => (p.dx - m.dx) * n.dx + (p.dy - m.dy) * n.dy;
  final out = <Offset>[];
  for (var i = 0; i < poly.length; i++) {
    final p = poly[i], q = poly[(i + 1) % poly.length];
    final sp = side(p), sq = side(q);
    if (sp <= 0) out.add(p);
    if ((sp < 0 && sq > 0) || (sp > 0 && sq < 0)) {
      out.add(Offset.lerp(p, q, sp / (sp - sq))!);
    }
  }
  return out;
}

/// Splits [size] into glass shards around [origin]: Voronoi cells of jittered ring-and-spoke
/// seeds. Small near the impact, large far away. The cells tile the screen exactly.
/// Run once per transition, never per frame.
List<Shard> buildShards(Size size, Offset origin, int seed, {bool lite = false}) {
  final rnd = math.Random(seed);
  final screen = Offset.zero & size;
  final far = [screen.topLeft, screen.topRight, screen.bottomLeft, screen.bottomRight]
      .map((c) => (origin - c).distance)
      .reduce(math.max);
  final spokes = lite ? 7 : 11;
  final grow = lite ? 1.9 : 1.55;
  final seeds = <Offset>[];
  final reach = screen.inflate(size.shortestSide * .12);
  var r = far * .075, ring = 0;
  while (r <= far * 1.1) {
    final step = 2 * math.pi / spokes;
    final off = rnd.nextDouble() * step + (ring.isOdd ? step / 2 : 0);
    for (var i = 0; i < spokes; i++) {
      final ang = off + (i + (rnd.nextDouble() - .5) * .6) * step;
      final rad = r * (1 + (rnd.nextDouble() - .5) * .3);
      final p = origin + Offset.fromDirection(ang, rad);
      if (reach.contains(p)) seeds.add(p);
    }
    r *= grow;
    ring++;
  }
  final out = <Shard>[];
  final box = [screen.topLeft, screen.topRight, screen.bottomRight, screen.bottomLeft];
  for (var i = 0; i < seeds.length; i++) {
    var poly = box;
    for (var j = 0; j < seeds.length && poly.length > 2; j++) {
      if (j != i) poly = _clip(poly, seeds[i], seeds[j]);
    }
    if (poly.length < 3) continue;
    final area = polygonArea(poly);
    if (area < 4) continue;
    var cx = 0.0, cy = 0.0, a2 = 0.0;
    for (var k = 0; k < poly.length; k++) {
      final p = poly[k], q = poly[(k + 1) % poly.length];
      final cr = p.dx * q.dy - q.dx * p.dy;
      a2 += cr;
      cx += (p.dx + q.dx) * cr;
      cy += (p.dy + q.dy) * cr;
    }
    final c = a2.abs() < 1e-6
        ? poly.first
        : Offset(cx / (3 * a2), cy / (3 * a2));
    bool onBorder(Offset p, Offset q) =>
        (p.dx.abs() < .5 && q.dx.abs() < .5) ||
        ((p.dx - size.width).abs() < .5 && (q.dx - size.width).abs() < .5) ||
        (p.dy.abs() < .5 && q.dy.abs() < .5) ||
        ((p.dy - size.height).abs() < .5 && (q.dy - size.height).abs() < .5);
    out.add(Shard(
      poly,
      c,
      ((c - origin).distance / far).clamp(0.0, 1.0),
      (rnd.nextDouble() - .5) * .1,
      [for (final p in poly) ((p - origin).distance / far).clamp(0.0, 1.0)],
      [for (var k = 0; k < poly.length; k++) onBorder(poly[k], poly[(k + 1) % poly.length])],
      [
        for (var k = 0; k < poly.length; k++)
          () {
            final p = poly[k], q = poly[(k + 1) % poly.length];
            final e = q - p, m = (p + q) / 2 - origin;
            final l = e.distance * m.distance;
            return l > 0 && (e.dx * m.dx + e.dy * m.dy).abs() / l > .6;
          }()
      ],
    ));
  }
  return out;
}

double _sm(double a, double b, double t) {
  final x = ((t - a) / (b - a)).clamp(0.0, 1.0);
  return x * x * (3 - 2 * x);
}

/// Cracking glass. A: crack lines run out from the impact. B: the pieces open a little and
/// light (white to light mode, black and grey to dark mode) shows through the cracks.
/// C: each piece shrinks to its own centre, near ones first, and fades. The new theme is
/// live underneath. No saveLayer, no clip, no blur: all pieces go out in ONE drawVertices call
/// (triangle fan per piece, old image as shader). The glow is 2-3 wide low-alpha strokes.
class GlassPainter extends CustomPainter {
  GlassPainter(ShatterPaintArgs a)
      : image = a.image,
        origin = a.origin,
        lite = a.lite,
        keep = a.keep,
        toDark = a.toDark,
        seed = a.seed,
        progress = a.progress,
        super(repaint: a.progress);

  final ui.Image image;
  final Offset origin;
  final bool lite, toDark;
  final int seed;
  final RRect? keep;
  final Animation<double> progress;

  Size? _size;
  List<Shard> _shards = const [];
  // Per-run buffers: the fan of a shard is vertex 0 (centroid) plus its polygon points.
  Float32List _pos = Float32List(0), _tex = Float32List(0);
  Int32List _col = Int32List(0);
  Uint16List _idx = Uint16List(0);
  List<int> _base = const [];
  ui.ImageShader? _shader;
  final _cracks = Path(), _minor = Path(), _tip = Path();
  final _fill = Paint();
  final _line = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..isAntiAlias = true;

  /// The pieces, built on first paint for the current size.
  List<Shard> shardsFor(Size size) {
    if (_size != size) {
      _size = size;
      _shards = buildShards(size, origin, seed, lite: lite);
      final sx = image.width / size.width, sy = image.height / size.height;
      var nv = 0, nt = 0;
      for (final s in _shards) {
        nv += s.pts.length + 1;
        nt += s.pts.length;
      }
      _pos = Float32List(nv * 2);
      _tex = Float32List(nv * 2);
      _col = Int32List(nv);
      _idx = Uint16List(nt * 3);
      _base = [];
      var v = 0, t = 0;
      for (final s in _shards) {
        _base.add(v);
        final n = s.pts.length;
        _tex[v * 2] = s.c.dx * sx;
        _tex[v * 2 + 1] = s.c.dy * sy;
        for (var k = 0; k < n; k++) {
          _tex[(v + 1 + k) * 2] = s.pts[k].dx * sx;
          _tex[(v + 1 + k) * 2 + 1] = s.pts[k].dy * sy;
          _idx[t++] = v;
          _idx[t++] = v + 1 + k;
          _idx[t++] = v + 1 + (k + 1) % n;
        }
        v += n + 1;
      }
      _shader?.dispose();
      _shader = ui.ImageShader(image, TileMode.clamp, TileMode.clamp, Matrix4.identity().storage);
    }
    return _shards;
  }

  /// Frees the shader. The widget calls it when the run ends.
  void release() {
    _shader?.dispose();
    _shader = null;
  }

  static const gap = 8.0; // dp, how far a piece moves from the impact

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value.clamp(0.0, 1.0);
    final screen = Offset.zero & size;
    final src = Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble());
    final shards = shardsFor(size);
    final far = [screen.topLeft, screen.topRight, screen.bottomLeft, screen.bottomRight]
        .map((c) => (origin - c).distance)
        .reduce(math.max);

    final core = toDark ? const Color(0xFF000000) : const Color(0xFFFFFFFF);
    final halo = toDark ? const Color(0xFF3A3A3A) : const Color(0xFFE6F0FF);
    // Crack front: leaves the impact, reaches the far corner at t = .4 (slight ease-out).
    final fx = (t / .4).clamp(0.0, 1.0);
    final front = (.6 * fx + .4 * Curves.easeOutQuad.transform(fx)) * 1.05;
    final glowK = _sm(.05, .3, t) * (1 - _sm(.6, .95, t));
    final lineA = 1 - _sm(.8, 1, t);

    _cracks.reset();
    _minor.reset();
    _tip.reset();
    final split = t > .08;
    if (!split) {
      canvas.drawImageRect(image, src, screen, _fill);
    }
    for (var si = 0; si < shards.length; si++) {
      final s = shards[si];
      final base = _base[si];
      // One smooth move per piece, starting soon after the front reaches it: near ones first.
      final local = ((t - (.08 + .4 * s.d)) / .5).clamp(0.0, 1.0);
      final e = Curves.easeInOutCubic.transform(local);
      final open = Curves.easeOutCubic.transform(local);
      final sc = 1 - e;
      // Gone: collapse to a point, so its triangles cost nothing.
      final dead = sc < .01;
      final dir = s.c - origin;
      final dist = dir.distance;
      final shift = dist < 1 ? Offset.zero : dir / dist * (open * gap);
      final ang = s.spin * 6 * e;
      final at = s.c + shift;
      final cs = math.cos(ang) * sc, sn = math.sin(ang) * sc;
      final color = ((255 * (1 - _sm(.4, 1, local))).round() << 24) | 0xFFFFFF;
      _pos[base * 2] = at.dx;
      _pos[base * 2 + 1] = at.dy;
      _col[base] = color;
      for (var i = 0; i < s.pts.length; i++) {
        final v = s.pts[i] - s.c;
        _pos[(base + 1 + i) * 2] = at.dx + (dead ? 0 : v.dx * cs - v.dy * sn);
        _pos[(base + 1 + i) * 2 + 1] = at.dy + (dead ? 0 : v.dx * sn + v.dy * cs);
        _col[base + 1 + i] = color;
      }
      if (dead) continue;
      Offset tf(Offset p) {
        final v = p - s.c;
        return at + Offset(v.dx * cs - v.dy * sn, v.dx * sn + v.dy * cs);
      }

      for (var i = 0; i < s.pts.length; i++) {
        if (s.skip[i]) continue;
        final j = (i + 1) % s.pts.length;
        final d0 = s.vd[i], d1 = s.vd[j];
        final near = d0 <= d1 ? i : j, farI = d0 <= d1 ? j : i;
        final dn = s.vd[near], df = s.vd[farI];
        if (front <= dn) continue;
        final f = front >= df ? 1.0 : (front - dn) / (df - dn);
        final a = tf(s.pts[near]), b = tf(s.pts[farI]);
        final end = Offset(a.dx + (b.dx - a.dx) * f, a.dy + (b.dy - a.dy) * f);
        (s.radial[i] ? _cracks : _minor)
          ..moveTo(a.dx, a.dy)
          ..lineTo(end.dx, end.dy);
        if (f < 1) {
          // Bright flash on the growing tip, where the front passes.
          final g = math.max(0.0, f - .35);
          _tip
            ..moveTo(a.dx + (b.dx - a.dx) * g, a.dy + (b.dy - a.dy) * g)
            ..lineTo(end.dx, end.dy);
        }
      }
    }
    if (split) {
      final vs = ui.Vertices.raw(ui.VertexMode.triangles, _pos,
          textureCoordinates: _tex, colors: _col, indices: _idx);
      canvas.drawVertices(vs, BlendMode.modulate, _fill..shader = _shader);
      _fill.shader = null;
      vs.dispose();
    }

    // Light through the cracks: a soft halo faked with wide low-alpha strokes (no blur),
    // then a thin core. Main (radial) cracks are brighter and wider; cross cracks are fine.
    void stroke(Path p, double w, Color c) {
      _line
        ..strokeWidth = w
        ..color = c;
      canvas.drawPath(p, _line);
    }

    final hs = (lite ? .3 : .6) * glowK;
    stroke(_cracks, 14, halo.withValues(alpha: hs * .25));
    stroke(_cracks, 9, halo.withValues(alpha: hs * .4));
    stroke(_cracks, 5, halo.withValues(alpha: hs * .5));
    stroke(_minor, 8, halo.withValues(alpha: hs * .2));
    stroke(_minor, 4, halo.withValues(alpha: hs * .3));
    stroke(_minor, .8 + .5 * math.min(1.0, t / .4), core.withValues(alpha: .8 * lineA));
    stroke(_tip, 3, core.withValues(alpha: lineA));
    stroke(_cracks, 1.2 + 1.3 * math.min(1.0, t / .4), core.withValues(alpha: .95 * lineA));

    // Impact flash at the origin.
    final flash = _sm(0, .08, t) * (1 - _sm(.12, .5, t));
    if (flash > 0) {
      final rad = far * .22;
      canvas.drawCircle(
          origin,
          rad,
          Paint()
            ..shader = ui.Gradient.radial(origin, rad,
                [halo.withValues(alpha: .75 * flash), halo.withValues(alpha: 0)]));
    }

    // The control stays above the glass (its old picture), then fades as the live one shows.
    final k = keep;
    if (k != null) {
      final a = 1 - ((t - .55) / .25).clamp(0.0, 1.0);
      if (a > 0) {
        final sx = image.width / size.width, sy = image.height / size.height;
        canvas
          ..save()
          ..clipRRect(k, doAntiAlias: true)
          ..drawImageRect(
              image,
              Rect.fromLTRB(k.left * sx, k.top * sy, k.right * sx, k.bottom * sy),
              k.outerRect,
              Paint()..color = Color.fromRGBO(0, 0, 0, a))
          ..restore();
      }
    }
  }

  @override
  bool shouldRepaint(GlassPainter old) =>
      old.image != image ||
      old.origin != origin ||
      old.lite != lite ||
      old.toDark != toDark ||
      old.keep != keep ||
      old.progress != progress;
}
