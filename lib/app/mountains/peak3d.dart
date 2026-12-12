import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../design/design.dart';
import '../safe_error.dart';
import '../settings/credits_sheet.dart';
import 'mountain_page_view.dart' show HeroPlaceholder;
import 'mountains_tab_view.dart' show fmtInt;

/// Peaks with a bundled 3D model (assets/peaks3d/, baked by tool/geo/bake_peak3d.py) -> start yaw in degrees.
const peak3dIds = {'peak:Q60967': 150.0, 'peak:Q513': 70.0};

const _tilt = math.pi / 6, _fov = math.pi / 6; // camera elevation and vertical field of view, both 30 deg
const _dragRad = 0.008; // yaw per dragged logical pixel
const _lift = 0.04; // km that route and markers sit above the ground

/// A named point on the model (camps, summit). [u], [v]: grid position in -1..1 (west-east, north-south).
typedef Peak3dMarker = ({String name, String tag, int metres, double u, double v});

/// Fixed tilt and field of view, turning about the vertical axis through the box centre. One camera for the mesh,
/// the route and the markers.
class _Camera {
  _Camera(Peak3dGeometry g, double yaw, this.w, this.h)
      : dist = 11.5 * g.sizeKm / 7 * math.max(1.0, 0.9 * h / w),
        focal = h / 2 / math.tan(_fov / 2),
        cy = math.cos(yaw),
        sy = math.sin(yaw),
        lookY = g.peakY * 0.45;

  final double w, h, dist, focal, cy, sy, lookY;
  final double ct = math.cos(_tilt), st = math.sin(_tilt);

  /// Screen x, y of the model point, written to out[i], out[i + 1].
  void put(double x, double y, double z, Float32List out, int i) {
    final dy = y - lookY, px = x * cy + z * sy, pz = z * cy - x * sy;
    final scale = focal / (dist - (dy * st + pz * ct));
    out[i] = w / 2 + px * scale;
    out[i + 1] = h / 2 - (dy * ct - pz * st) * scale;
  }

  /// The eye in model coordinates.
  (double, double, double) get eye => (-dist * ct * sy, lookY + dist * st, dist * ct * cy);
}

/// Height grid as a mesh in km, true scale. Row 0 = north (-z), column 0 = west (-x).
class Peak3dGeometry {
  Peak3dGeometry._(this.n, this.sizeKm, this.peakY, this.xyz, this.colors, this.markers, List<(double, double)> way) {
    orders = List.generate(8, _order, growable: false);
    route = _drape(way);
  }

  /// [bin]: n x n uint16 LE metres. [meta]: JSON with grid, sizeKm, base and optional markers, route.
  /// Throws [FormatException].
  factory Peak3dGeometry.parse(Uint8List bin, String meta) {
    final m = jsonDecode(meta);
    if (m is! Map) throw const FormatException('peak meta is not a map');
    final n = m['grid'], size = m['sizeKm'], base = m['base'];
    // 256 x 256 vertices is the most a Uint16 index reaches.
    if (n is! int || n < 2 || n > 256 || size is! num || !(size > 0 && size <= 100) || base is! num || !base.isFinite) {
      throw const FormatException('bad peak meta');
    }
    if (bin.length != n * n * 2) throw const FormatException('bad peak height grid size');
    final heights = ByteData.sublistView(bin);
    final xyz = Float32List(n * n * 3);
    final colors = Int32List(n * n);
    var peakY = 0.0;
    for (var i = 0; i < n * n; i++) {
      final u = (i % n) / (n - 1) * 2 - 1, v = (i ~/ n) / (n - 1) * 2 - 1;
      final y = (heights.getUint16(i * 2, Endian.little) - base) / 1000;
      peakY = math.max(peakY, y);
      xyz[i * 3] = u * size / 2;
      xyz[i * 3 + 1] = y;
      xyz[i * 3 + 2] = v * size / 2;
      // Radial edge fade: the square reads as an island. White with alpha: "modulate" then fades the texture
      // once (a grey colour as well would darken it twice).
      final t = ((math.sqrt(u * u + v * v) - 0.62) / 0.36).clamp(0.0, 1.0);
      colors[i] = ((1 - t * t * (3 - 2 * t)) * 255).round() << 24 | 0x00FFFFFF;
    }
    bool inside(Object? v) => v is num && v >= -1 && v <= 1;
    final markers = <Peak3dMarker>[];
    final way = <(double, double)>[];
    final rawMarkers = m['markers'] ?? const [], rawRoute = m['route'] ?? const [];
    if (rawMarkers is! List || rawMarkers.length > 16 || rawRoute is! List || rawRoute.length > 64) {
      throw const FormatException('bad peak markers');
    }
    for (final p in rawMarkers) {
      if (p is! Map) throw const FormatException('bad peak marker');
      final name = p['name'], tag = p['tag'], metres = p['m'], u = p['u'], v = p['v'];
      if (name is! String || name.isEmpty || name.length > 40 || tag is! String || tag.isEmpty || tag.length > 8 || metres is! int || !inside(u) || !inside(v)) {
        throw const FormatException('bad peak marker');
      }
      markers.add((name: name, tag: tag, metres: metres, u: (u as num).toDouble(), v: (v as num).toDouble()));
    }
    for (final p in rawRoute) {
      if (p is! List || p.length != 2 || !inside(p[0]) || !inside(p[1])) throw const FormatException('bad peak route');
      way.add(((p[0] as num).toDouble(), (p[1] as num).toDouble()));
    }
    return Peak3dGeometry._(n, size.toDouble(), peakY, xyz, colors, markers, way);
  }

  final int n;
  final double sizeKm, peakY;
  final Float32List xyz;
  final Int32List colors;
  final List<Peak3dMarker> markers;

  /// The route line on the ground: x, y, z per point, one point per grid cell or closer.
  late final Float32List route;

  /// Mesh height (km) at grid position [u], [v] in -1..1.
  double heightAt(double u, double v) {
    final gx = ((u + 1) / 2 * (n - 1)).clamp(0.0, n - 1.0), gz = ((v + 1) / 2 * (n - 1)).clamp(0.0, n - 1.0);
    final col = math.min(gx.floor(), n - 2), row = math.min(gz.floor(), n - 2);
    final fx = gx - col, fz = gz - row, i = (row * n + col) * 3 + 1;
    return (xyz[i] * (1 - fx) + xyz[i + 3] * fx) * (1 - fz) + (xyz[i + n * 3] * (1 - fx) + xyz[i + n * 3 + 3] * fx) * fz;
  }

  /// The model point of a marker or route position, just above the ground.
  (double, double, double) pointAt(double u, double v) => (u * sizeKm / 2, heightAt(u, v) + _lift, v * sizeKm / 2);

  Float32List _drape(List<(double, double)> way) {
    final out = <double>[];
    for (var i = 0; i + 1 < way.length; i++) {
      final (u0, v0) = way[i];
      final (u1, v1) = way[i + 1];
      final steps = math.max(1, (math.sqrt((u1 - u0) * (u1 - u0) + (v1 - v0) * (v1 - v0)) * (n - 1) / 2).ceil());
      for (var k = i == 0 ? 0 : 1; k <= steps; k++) {
        final (x, y, z) = pointAt(u0 + (u1 - u0) * k / steps, v0 + (v1 - v0) * k / steps);
        out.addAll([x, y, z]);
      }
    }
    return Float32List.fromList(out);
  }

  /// The eye in model coordinates at [yaw] (view size [w] x [h]).
  (double, double, double) eyeAt(double yaw, double w, double h) => _Camera(this, yaw, w, h).eye;

  /// Screen position of each marker's dot at [yaw], and whether terrain hides it.
  (List<Offset>, List<bool>) dotsAt(double yaw, double w, double h, List<Peak3dMarker> of) {
    final camera = _Camera(this, yaw, w, h), eye = camera.eye;
    final at = Float32List(2);
    final dots = <Offset>[];
    final behind = <bool>[];
    for (final m in of) {
      final (x, y, z) = pointAt(m.u, m.v);
      camera.put(x, y, z, at, 0);
      dots.add(Offset(at[0], at[1]));
      behind.add(hidden(eye, x, y, z));
    }
    return (dots, behind);
  }

  /// True when terrain is between the model point and the [eye].
  bool hidden((double, double, double) eye, double x, double y, double z) {
    final (ex, ey, ez) = eye;
    final dx = ex - x, dy = ey - y, dz = ez - z, half = sizeKm / 2;
    final step = sizeKm / (n - 1) / math.max(math.sqrt(dx * dx + dz * dz), 0.001);
    // Starts two cells out: the point's own slope does not hide it.
    for (var t = 2 * step; t < 1; t += step) {
      final u = (x + dx * t) / half, v = (z + dz * t) / half, ray = y + dy * t;
      if (u.abs() > 1 || v.abs() > 1 || ray > peakY) break;
      if (u * u + v * v > 0.64) continue; // faded terrain hides nothing
      if (heightAt(u, v) > ray) return true;
    }
    return false;
  }

  /// Triangle indices per yaw octant, far to near (painter's order; there is no depth buffer).
  late final List<Uint16List> orders;

  Uint16List orderFor(double yaw) => orders[(yaw % (2 * math.pi)) ~/ (math.pi / 4) % 8];

  Uint16List _order(int octant) {
    final yaw = (octant + 0.5) * math.pi / 4;
    final dx = -math.sin(yaw), dz = math.cos(yaw); // direction to the camera in grid space
    final majorX = dx.abs() > dz.abs();
    final cells = n - 1;
    final out = Uint16List(cells * cells * 6);
    var k = 0;
    for (var a = 0; a < cells; a++) {
      for (var b = 0; b < cells; b++) {
        var col = majorX ? a : b, row = majorX ? b : a;
        if (dx < 0) col = cells - 1 - col;
        if (dz < 0) row = cells - 1 - row;
        final i = row * n + col;
        out[k++] = i;
        out[k++] = i + n;
        out[k++] = i + 1;
        out[k++] = i + 1;
        out[k++] = i + n;
        out[k++] = i + n + 1;
      }
    }
    return out;
  }

  /// Writes screen x, y per vertex into [out] (length 2 n n).
  void project(double yaw, double w, double h, Float32List out) {
    final camera = _Camera(this, yaw, w, h);
    for (var i = 0; i < n * n; i++) {
      camera.put(xyz[i * 3], xyz[i * 3 + 1], xyz[i * 3 + 2], out, i * 2);
    }
  }
}

/// Gap from [p] to the nearest edge of [r] (0 inside).
double _gap(Rect r, Offset p) => (Offset(p.dx.clamp(r.left, r.right), p.dy.clamp(r.top, r.bottom)) - p).distance;

/// Places a label box by each dot that wants one, first come first served. A box is inside [bounds], clear of
/// [keepOut] and other boxes, and clearly nearer its own dot than any other dot, so it cannot be read as another
/// point's name; a leader line does not pass a dot or a box. Null: not wanted, or no such place (dot only).
List<Rect?> placeLabels(List<Offset> dots, List<bool> wanted, List<Size> sizes, Rect bounds, List<Rect> keepOut) {
  final taken = [...keepOut];
  final leaders = <Offset>[]; // points along the leader lines so far

  Rect? place(int i) {
    final a = dots[i], w = sizes[i].width, h = sizes[i].height;
    for (final gap in const [6.0, 14.0, 26.0]) {
      for (final at in [
        Offset(a.dx + gap, a.dy - h / 2), // right
        Offset(a.dx - gap - w, a.dy - h / 2), // left
        Offset(a.dx - w / 2, a.dy - gap - h), // above
        Offset(a.dx - w / 2, a.dy + gap), // below
        Offset(a.dx + gap, a.dy - gap - h),
        Offset(a.dx - gap - w, a.dy - gap - h),
        Offset(a.dx + gap, a.dy + gap),
        Offset(a.dx - gap - w, a.dy + gap),
      ]) {
        final r = at & sizes[i];
        if (r.left < bounds.left || r.top < bounds.top || r.right > bounds.right || r.bottom > bounds.bottom) continue;
        if (taken.any(r.overlaps) || leaders.any(r.contains)) continue;
        final own = _gap(r, a);
        var clear = true;
        for (var j = 0; j < dots.length && clear; j++) {
          clear = j == i || _gap(r, dots[j]) >= own + 6;
        }
        if (!clear) continue;
        final near = Offset(a.dx.clamp(r.left, r.right), a.dy.clamp(r.top, r.bottom));
        final line = [for (var k = 1; k < 12; k++) Offset.lerp(a, near, k / 12)!];
        if (own > 10) {
          final crosses = line.any((p) =>
              taken.any((t) => t.contains(p)) ||
              [for (var j = 0; j < dots.length; j++) j].any((j) => j != i && (dots[j] - p).distance < 7));
          if (crosses) continue;
          leaders.addAll(line);
        }
        taken.add(r.inflate(2));
        return r;
      }
    }
    return null;
  }

  return [for (var i = 0; i < dots.length; i++) wanted[i] ? place(i) : null];
}

/// A loaded model. The holder disposes [image].
class Peak3dModel {
  const Peak3dModel(this.geometry, this.image);
  final Peak3dGeometry geometry;
  final ui.Image image;
}

typedef Peak3dLoader = Future<Peak3dModel> Function(String peakId);

Future<Peak3dModel> loadPeak3d(String peakId) async {
  final stem = 'assets/peaks3d/${peakId.replaceFirst('peak:', '')}';
  Future<Uint8List> bytes(String ext) async {
    final d = await rootBundle.load('$stem.$ext');
    return d.buffer.asUint8List(d.offsetInBytes, d.lengthInBytes);
  }

  final geometry = Peak3dGeometry.parse(await bytes('bin'), await rootBundle.loadString('$stem.json'));
  final codec = await ui.instantiateImageCodec(await bytes('webp'));
  try {
    return Peak3dModel(geometry, (await codec.getNextFrame()).image);
  } finally {
    codec.dispose();
  }
}

class _Turn extends Intent {
  const _Turn(this.degrees);
  final double degrees;
}

/// Rotatable terrain model for the mountain page hero (T-041). Horizontal drag only, so the page still scrolls.
class Peak3dView extends StatefulWidget {
  const Peak3dView({super.key, required this.peakId, required this.name, this.loader = loadPeak3d});

  final String peakId;
  final String name;
  final Peak3dLoader loader;

  @override
  State<Peak3dView> createState() => _Peak3dViewState();
}

class _Peak3dViewState extends State<Peak3dView> with SingleTickerProviderStateMixin {
  late final _yaw = ValueNotifier<double>((peak3dIds[widget.peakId] ?? 0) * math.pi / 180);
  late final _appear = AnimationController(vsync: this);
  Peak3dModel? _model;
  _PeakScene? _scene;
  bool _failed = false, _turned = false, _focus = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final model = await widget.loader(widget.peakId);
      if (!mounted) {
        model.image.dispose();
        return;
      }
      setState(() {
        _model = model;
        _scene = _PeakScene(model);
      });
      _appear.duration = Motion.of(context, Motion.base);
      unawaited(_appear.forward());
    } catch (e) {
      debugPrint('Peak 3D: ${safeError(e)}');
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    _scene?.dispose();
    _model?.image.dispose();
    _appear.dispose();
    _yaw.dispose();
    super.dispose();
  }

  void _turn(double radians) {
    _yaw.value += radians;
    if (!_turned) setState(() => _turned = true);
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) return const HeroPlaceholder();
    final scene = _scene;
    if (scene == null) return const SizedBox.expand(); // loading: the page background
    final caption = TextStyles.bodySm.copyWith(fontSize: 12);
    final scaler = TextStyles.capped(context);
    scene.layoutLabels(caption.copyWith(color: Palette.ink), scaler);
    final markers = scene.geometry.markers;
    final route = markers.isEmpty
        ? ''
        : ' Route, camp positions approximate: '
            '${markers.map((m) => '${m.name} ${fmtInt(m.metres)} metres').join(', ')}.';
    final view = ClipRect(
      child: RepaintBoundary(
        child: Stack(
          fit: StackFit.expand,
          children: [
            Semantics(
              container: true,
              label: '3D model of ${widget.name}. Drag sideways to turn.$route',
              onIncrease: () => _turn(math.pi / 4),
              onDecrease: () => _turn(-math.pi / 4),
              child: FocusableActionDetector(
                onShowFocusHighlight: (v) => setState(() => _focus = v),
                shortcuts: const {
                  SingleActivator(LogicalKeyboardKey.arrowLeft): _Turn(-15),
                  SingleActivator(LogicalKeyboardKey.arrowRight): _Turn(15),
                },
                actions: {_Turn: CallbackAction<_Turn>(onInvoke: (i) => _turn(i.degrees * math.pi / 180))},
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  excludeFromSemantics: true,
                  onHorizontalDragUpdate: (d) => _turn(d.delta.dx * _dragRad),
                  child: DecoratedBox(
                    position: DecorationPosition.foreground,
                    decoration: BoxDecoration(
                      border: _focus ? Border.all(color: Palette.focus, width: Line.focus) : null,
                    ),
                    child: CustomPaint(painter: _PeakPainter(scene, _yaw, _appear)),
                  ),
                ),
              ),
            ),
            Positioned(
              left: Gap.x2,
              bottom: Gap.x2,
              height: Gap.tap, // same box as the link: the two captions share a baseline
              child: IgnorePointer(
                child: ExcludeSemantics(
                  child: AnimatedOpacity(
                    opacity: _turned ? 0 : 1,
                    duration: Motion.of(context, Motion.base),
                    curve: Motion.ease,
                    child: Center(
                      child: Text('Drag to turn', style: caption.copyWith(color: Palette.ink3), textScaler: scaler),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              right: Gap.x2,
              bottom: Gap.x2,
              child: Press(
                onTap: () => unawaited(showCreditsSheet(context)),
                radius: Corners.full,
                label: 'Terrain data credits',
                child: SizedBox(
                  height: Gap.tap,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minWidth: Gap.tap),
                    child: Center(
                      widthFactor: 1,
                      child: Text(
                        'Terrain data',
                        style: caption.copyWith(
                            color: Palette.ink2, decoration: TextDecoration.underline, decorationColor: Palette.ink2),
                        textScaler: scaler,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    if (markers.isEmpty) return view;
    // The model carries short tags; names and heights stand still below it, so nothing can be misread.
    return Column(
      children: [
        Expanded(child: view),
        ExcludeSemantics(
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: Gap.x3,
            children: [
              for (final m in markers)
                Text(
                  [m.tag, if (m.name != m.tag && !m.name.startsWith('Camp ')) m.name, '${fmtInt(m.metres)} m'].join(' '),
                  style: caption.copyWith(color: Palette.ink2),
                  textScaler: scaler,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Per-model draw buffers, reused every frame.
class _PeakScene {
  _PeakScene(Peak3dModel model)
      : geometry = model.geometry,
        screen = Float32List(model.geometry.n * model.geometry.n * 2),
        uv = Float32List(model.geometry.n * model.geometry.n * 2),
        shader = ui.ImageShader(
          model.image,
          TileMode.clamp,
          TileMode.clamp,
          Float64List(16)
            ..[0] = 1
            ..[5] = 1
            ..[10] = 1
            ..[15] = 1,
          filterQuality: FilterQuality.low,
        ) {
    final n = geometry.n;
    for (var i = 0; i < n * n; i++) {
      uv[i * 2] = (i % n) / (n - 1) * model.image.width;
      uv[i * 2 + 1] = (i ~/ n) / (n - 1) * model.image.height;
    }
  }

  final Peak3dGeometry geometry;
  final Float32List screen, uv;
  final ui.ImageShader shader;

  /// Marker labels in placing order: summit, base camp, then from the top down.
  late final List<Peak3dMarker> ranked = () {
    final m = geometry.markers;
    return m.length < 3 ? [...m.reversed] : [m.last, m.first, ...m.sublist(1, m.length - 1).reversed];
  }();
  List<TextPainter> labels = const [];
  TextScaler? _scaler;

  void layoutLabels(TextStyle style, TextScaler scaler) {
    if (scaler == _scaler) return;
    _disposeLabels();
    _scaler = scaler;
    labels = [
      for (final m in ranked)
        TextPainter(
          text: TextSpan(text: m.tag, style: style),
          textDirection: TextDirection.ltr,
          textScaler: scaler,
          maxLines: 1,
        )..layout(),
    ];
  }

  void _disposeLabels() {
    for (final l in labels) {
      l.dispose();
    }
  }

  void dispose() {
    _disposeLabels();
    shader.dispose();
  }
}

class _PeakPainter extends CustomPainter {
  _PeakPainter(this.scene, this.yaw, this.appear) : super(repaint: Listenable.merge([yaw, appear]));

  final _PeakScene scene;
  final ValueNotifier<double> yaw;
  final Animation<double> appear;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final g = scene.geometry;
    g.project(yaw.value, size.width, size.height, scene.screen);
    final vertices = ui.Vertices.raw(
      ui.VertexMode.triangles,
      scene.screen,
      textureCoordinates: scene.uv,
      colors: g.colors,
      indices: g.orderFor(yaw.value),
    );
    // Fade-in only: one layer, so the far side does not show through the near side. No layer after that.
    final fading = appear.value < 1;
    if (fading) canvas.saveLayer(rect, Paint()..color = Color.fromRGBO(0, 0, 0, Motion.ease.transform(appear.value)));
    canvas.drawVertices(vertices, BlendMode.modulate, Paint()..shader = scene.shader);
    vertices.dispose();
    if (g.markers.isNotEmpty) _paintRoute(canvas, size, g);
    if (fading) canvas.restore();
  }

  void _paintRoute(Canvas canvas, Size size, Peak3dGeometry g) {
    final camera = _Camera(g, yaw.value, size.width, size.height), eye = camera.eye;
    final at = Float32List(2);
    Offset screen(double x, double y, double z) {
      camera.put(x, y, z, at, 0);
      return Offset(at[0], at[1]);
    }

    // Route: a light line on a dark casing (reads on snow and rock); dim and uncased behind terrain.
    final seen = Path(), behind = Path();
    Offset? last;
    var lastHidden = false;
    for (var i = 0; i < g.route.length; i += 3) {
      final x = g.route[i], y = g.route[i + 1], z = g.route[i + 2];
      final p = screen(x, y, z), h = g.hidden(eye, x, y, z);
      if (last != null) {
        (h || lastHidden ? behind : seen)
          ..moveTo(last.dx, last.dy)
          ..lineTo(p.dx, p.dy);
      }
      last = p;
      lastHidden = h;
    }
    Paint line(Color c, double width) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = width
      ..color = c;
    canvas.drawPath(behind, line(Palette.ink.withValues(alpha: .3), 1));
    canvas.drawPath(seen, line(Palette.scrim, 3.5));
    canvas.drawPath(seen, line(Palette.ink, 1.5));

    final (dots, behindTerrain) = g.dotsAt(yaw.value, size.width, size.height, scene.ranked);
    for (var i = 0; i < dots.length; i++) {
      final h = behindTerrain[i];
      canvas.drawCircle(dots[i], 4.5, Paint()..color = Palette.scrim.withValues(alpha: h ? .25 : .6));
      canvas.drawCircle(dots[i], 3, Paint()..color = Palette.ink.withValues(alpha: h ? .35 : 1));
    }

    const pad = Offset(Gap.x1, 1);
    // The Back button and the two captions keep their corners.
    final strip = size.height - Gap.x2 - Gap.tap;
    final boxes = placeLabels(
      dots,
      [for (final h in behindTerrain) !h],
      [for (final l in scene.labels) Size(l.width + pad.dx * 2, l.height + pad.dy * 2)],
      (Offset.zero & size).deflate(2),
      [
        const Rect.fromLTWH(0, 0, Gap.tap + Gap.x4, Gap.tap + Gap.x4),
        Rect.fromLTWH(0, strip, 104, size.height - strip),
        Rect.fromLTWH(size.width - 104, strip, 104, size.height - strip),
      ],
    );
    for (var i = 0; i < boxes.length; i++) {
      final box = boxes[i], a = dots[i];
      if (box == null) continue;
      final near = Offset(a.dx.clamp(box.left, box.right), a.dy.clamp(box.top, box.bottom));
      if ((near - a).distance > 10) canvas.drawLine(a, near, line(Palette.ink.withValues(alpha: .6), 1));
      canvas.drawRRect(RRect.fromRectAndRadius(box, const Radius.circular(6)), Paint()..color = Palette.scrim);
      scene.labels[i].paint(canvas, box.topLeft + pad);
    }
  }

  @override
  bool shouldRepaint(_PeakPainter old) => true; // rebuilt only on state changes (labels, text scale)
}
