import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../tokens/glass_tokens.dart';

/// Glass levels. The level sets the dark tint amount (more tint = calmer, more legible).
enum GlassLevel {
  base(0.70), // cards, bottom pill, map buttons
  raised(0.80), // sheets, dialogs, banners: text-heavy surfaces
  ;

  const GlassLevel(this.tint);
  final double tint;
}

/// Shader recipe B tuning (D-001, SPEC §10).
abstract final class GlassFx {
  static const ringBlur = 3.0; // blur radius (dp)
  static const ringWidth = 14.0; // refraction ring (dp)
  static const bend = 12.0; // max sample shift at the edge (dp)
  static const fringe = 0.16; // colour fringe on the bent edge (D-006); 0.10 was too faint
  static const frostSigma = 16.0; // fallback blur sigma
  static const contentBlur = 4.0; // GlassEntrance: content goes from this blur sigma to sharp
}

/// Entry progress for every [Glass] below (set by GlassEntrance).
/// An Opacity above a Glass puts it in an offscreen layer with an empty backdrop (black),
/// so the glass fades in its own shader and the content fades inside the glass.
class GlassAppear extends InheritedWidget {
  const GlassAppear({super.key, required this.box, required this.content, required this.blur, required super.child});

  /// 0..1: glass body. 0..1: content (opacity, and blur-to-sharp when [blur]).
  final Animation<double> box, content;
  final bool blur;

  static GlassAppear? maybeOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<GlassAppear>();

  @override
  bool updateShouldNotify(GlassAppear old) => old.box != box || old.content != content || old.blur != blur;
}

/// The compiled shader. Null = frosted fallback (no shader, load failed, or tests).
ui.FragmentProgram? glassProgram;

/// Test seam and developer switch: true = frosted fallback (recipe C).
final forceFrosted = ValueNotifier<bool>(false);

bool get useFrosted => forceFrosted.value || glassProgram == null || !ui.ImageFilter.isShaderFilterSupported;

/// Loads the glass shader once, before runApp. On failure the app uses the frosted glass.
Future<void> loadGlass() async {
  try {
    glassProgram = await ui.FragmentProgram.fromAsset('shaders/glass.frag');
  } catch (e) {
    debugPrint('Glass shader failed, frosted glass: ${e.runtimeType}');
  }
}

/// One glass surface. Put all surfaces of a screen under one [BackdropGroup].
/// The shader position is read in paint(), so moving glass (sheets, scroll) stays correct.
/// Rule: no RepaintBoundary between a moving ancestor and a Glass (paint must run when it moves).
/// Route transitions break that rule (page boundary, snapshot), so a Glass repaints on every tick
/// of its route's animations. Else a paint mid-transition keeps the slid rect (T-023 pill bug).
/// While a route transition runs, the shader glass paints the frosted body instead (T-023 fix loop 4).
class Glass extends StatelessWidget {
  const Glass({super.key, required this.radius, this.level = GlassLevel.base, required this.child});

  final double radius;
  final GlassLevel level;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final appear = GlassAppear.maybeOf(context);
    return ValueListenableBuilder<bool>(
      valueListenable: forceFrosted,
      builder: (context, _, _) => appear == null
          ? _surface(context, 1, child)
          : AnimatedBuilder(
              animation: Listenable.merge([appear.box, appear.content]),
              builder: (context, _) {
                final c = appear.content.value.clamp(0.0, 1.0);
                // Same tree at every value (also at 1): a changed tree remounts the content and its state (T-030).
                Widget inner = child;
                if (appear.blur) {
                  final s = (1 - c) * GlassFx.contentBlur;
                  inner = ImageFiltered(imageFilter: ui.ImageFilter.blur(sigmaX: s, sigmaY: s), enabled: c < 1, child: inner);
                }
                // Keep semantics while it fades in: TalkBack must not lose the card during the entrance.
                inner = Opacity(opacity: c, alwaysIncludeSemantics: true, child: inner);
                return _surface(context, appear.box.value.clamp(0.0, 1.0), inner);
              },
            ),
    );
  }

  Widget _surface(BuildContext context, double appear, Widget content) {
    final frosted = useFrosted;
    final filter = _GlassFilter(
      radius: radius,
      tint: level.tint,
      appear: appear,
      frosted: frosted,
      dpr: MediaQuery.devicePixelRatioOf(context),
      backdropKey: BackdropGroup.of(context)?.backdropKey,
      motion: _routeMotion(context),
      child: frosted ? CustomPaint(painter: _FrostPainter(radius, level.tint * appear, appear), child: content) : content,
    );
    // Shader: the shader draws the shape and its anti-aliased edge on a pixel-snapped rect; the clip is a
    // plain rect 2 dp larger, so it never cuts the rim. Root cause of the edge flicker (T-022, S24+ DPR 2.625):
    // a ClipRRect at a sub-pixel scroll offset cut the 1-2 px rim by a different amount each frame.
    // Frosted: the blur has no shape of its own, so it needs the round clip.
    return frosted
        ? ClipRRect(borderRadius: BorderRadius.circular(radius), child: filter)
        : ClipRect(clipper: const _Inflated(2), child: filter);
  }
}

/// Both animations of the enclosing route: push/pop of this route and of the route above it.
List<Animation<double>> _routeMotion(BuildContext context) {
  final route = ModalRoute.of(context);
  return [?route?.animation, ?route?.secondaryAnimation];
}

/// Screen rect that the last paint gave the glass shader. For tests.
@visibleForTesting
Rect? glassPaintedRect(RenderObject r) => r is _RenderGlass ? r._painted : null;

/// True while a route transition runs: shader glass then paints the frosted body. For tests.
@visibleForTesting
bool glassRouteMoving(RenderObject r) => r is _RenderGlass && r._moving;

class _Inflated extends CustomClipper<Rect> {
  const _Inflated(this.by);
  final double by;

  @override
  Rect getClip(Size size) => (Offset.zero & size).inflate(by);

  @override
  bool shouldReclip(_Inflated old) => old.by != by;
}

class _GlassFilter extends SingleChildRenderObjectWidget {
  const _GlassFilter({
    required this.radius,
    required this.tint,
    required this.appear,
    required this.frosted,
    required this.dpr,
    required this.backdropKey,
    required this.motion,
    super.child,
  });

  final double radius, tint, appear, dpr;
  final bool frosted;
  final BackdropKey? backdropKey;
  final List<Animation<double>> motion;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderGlass()..update(this);

  @override
  void updateRenderObject(BuildContext context, _RenderGlass renderObject) => renderObject.update(this);
}

class _RenderGlass extends RenderProxyBox {
  ui.FragmentShader? _shader;
  double _radius = 0, _tint = 0, _appear = 1, _dpr = 1;
  bool _frosted = true;
  BackdropKey? _key;
  List<Animation<double>> _motion = const [];
  Rect? _painted;
  final _clip = LayerHandle<ClipRRectLayer>();

  // A route transition fades the page: the page then paints into an offscreen layer whose pixel
  // origin is not the screen origin, so the shader's screen rect misses (T-023 cut glass mid-pop).
  bool get _moving => _motion.any((a) => a.isAnimating);

  void update(_GlassFilter w) {
    if (attached) {
      for (final a in _motion) {
        a.removeListener(markNeedsPaint);
      }
      for (final a in w.motion) {
        a.addListener(markNeedsPaint);
      }
    }
    _motion = w.motion;
    _radius = w.radius;
    _tint = w.tint;
    _appear = w.appear;
    _dpr = w.dpr;
    _frosted = w.frosted || glassProgram == null;
    _key = w.backdropKey;
    if (!_frosted) _shader ??= glassProgram!.fragmentShader();
    markNeedsPaint();
  }

  @override
  BackdropFilterLayer? get layer => super.layer as BackdropFilterLayer?;

  @override
  bool get alwaysNeedsCompositing => child != null;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    for (final a in _motion) {
      a.addListener(markNeedsPaint);
    }
  }

  @override
  void detach() {
    for (final a in _motion) {
      a.removeListener(markNeedsPaint);
    }
    super.detach();
  }

  @override
  void dispose() {
    _shader?.dispose();
    _clip.layer = null;
    super.dispose();
  }

  ui.ImageFilter _filter() {
    final r = _painted!;
    final shader = _shader;
    if (_frosted || shader == null || _moving) {
      final s = GlassFx.frostSigma * _appear;
      return ui.ImageFilter.blur(sigmaX: s, sigmaY: s);
    }
    final d = _dpr;
    // Snap to physical pixels: a sub-pixel rect moved the 2 px rim across pixel rows each
    // scroll frame (edge flicker). The shader anti-aliases the edge itself.
    final left = (r.left * d).roundToDouble(), top = (r.top * d).roundToDouble();
    final right = (r.right * d).roundToDouble(), bottom = (r.bottom * d).roundToDouble();
    var i = 2; // 0-1 is uSize, set by the engine.
    for (final v in [
      left, top, right - left, bottom - top,
      _radius * d, GlassFx.ringWidth * d, GlassFx.bend * d, GlassFx.ringBlur * d,
      Palette.bg.r, Palette.bg.g, Palette.bg.b, _tint,
      GlassFx.fringe, _appear,
    ]) {
      shader.setFloat(i++, v);
    }
    return ui.ImageFilter.shader(shader);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (child == null) return;
    // Screen rect including ancestor transforms (press scale, sheet slide, scroll, route transition).
    _painted = MatrixUtils.transformRect(getTransformTo(null), Offset.zero & size);
    layer ??= BackdropFilterLayer();
    layer!
      ..filter = _filter()
      ..backdropKey = _key;
    if (_frosted || !_moving) {
      _clip.layer = null;
      context.pushLayer(layer!, super.paint, offset);
      return;
    }
    // Frosted body for the transition: blur has no position, so the offscreen origin does not matter.
    final box = Offset.zero & size;
    _clip.layer = context.pushClipRRect(true, offset, box, RRect.fromRectAndRadius(box, Radius.circular(_radius)),
        (c, o) => c.pushLayer(layer!, (c, o) {
              c.canvas
                ..save()
                ..translate(o.dx, o.dy);
              _FrostPainter(_radius, _tint * _appear, _appear).paint(c.canvas, size);
              c.canvas.restore();
              super.paint(c, o);
            }, o),
        oldLayer: _clip.layer);
  }

}

/// Fallback (recipe C): tint plus a hairline rim lit from the top-left.
class _FrostPainter extends CustomPainter {
  _FrostPainter(this.radius, this.tint, this.appear);
  final double radius, tint, appear;

  @override
  void paint(Canvas canvas, Size size) {
    final rr = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius));
    canvas.drawRRect(rr, Paint()..color = Palette.bg.withValues(alpha: (tint - 0.1 * appear).clamp(0.0, 1.0)));
    if (appear <= 0) return;
    canvas.drawRRect(
      rr.deflate(0.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = Line.hairline
        ..color = Color.fromRGBO(255, 255, 255, appear)
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0x80FFFFFF), Color(0x14FFFFFF), Color(0x33FFFFFF)],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(_FrostPainter old) => old.radius != radius || old.tint != tint || old.appear != appear;
}
