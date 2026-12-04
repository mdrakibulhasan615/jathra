import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

import '../glass/glass.dart';
import '../tokens/glass_tokens.dart';
import 'press.dart';

/// Drag callbacks for the sheet header (grab bar + title).
typedef SheetDrag = ({
  GestureDragStartCallback start,
  GestureDragUpdateCallback update,
  GestureDragEndCallback end,
  GestureDragCancelCallback cancel,
});

/// Floating glass sheet: raised glass, radius 32, drag handle 36 x 4, title, optional close X (48 dp).
/// The header (8 + 4 + 48 = 60 dp high, full width) is the drag zone when [drag] is set.
/// TalkBack: the sheet node has a dismiss action ([onClose]).
/// [showGlassSheet] places it 8 dp from the screen edges, slides it (300 / 200 ms) and closes it on Back.
/// With a bounded height (in the sheet route) the [child] gets the free height: give it a scroll view.
class GlassSheet extends StatelessWidget {
  const GlassSheet({
    super.key,
    required this.title,
    required this.child,
    required this.onClose,
    this.closeLabel = 'Close',
    this.showClose = true,
    this.drag,
  });
  final String title, closeLabel;
  final Widget child;
  final VoidCallback onClose;
  final bool showClose;
  final SheetDrag? drag;

  @override
  Widget build(BuildContext context) {
    Widget header = Padding(
      padding: const EdgeInsets.fromLTRB(Gap.x6, Gap.x2, Gap.x2, 0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: Gap.x4),
              child: Container(
                  width: 36, height: 4, decoration: BoxDecoration(color: Palette.rimStrong, borderRadius: BorderRadius.circular(2))),
            ),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: Gap.tap),
            child: Row(
              children: [
                Expanded(child: Semantics(header: true, child: Text(title, style: TextStyles.title))),
                if (showClose)
                  Press(
                    onTap: onClose,
                    radius: Corners.full,
                    label: closeLabel,
                    child: SizedBox.square(
                        dimension: Gap.tap, child: Icon(Ph.x, size: IconSize.scaled(context, IconSize.md, max: 1.3), color: Palette.ink2)),
                  )
                else
                  const SizedBox(width: Gap.x4),
              ],
            ),
          ),
        ],
      ),
    );
    if (drag case final d?) {
      header = GestureDetector(
        behavior: HitTestBehavior.opaque,
        // Down: the first update holds the slop, so the sheet stays under the finger (1:1).
        dragStartBehavior: DragStartBehavior.down,
        onVerticalDragStart: d.start,
        onVerticalDragUpdate: d.update,
        onVerticalDragEnd: d.end,
        onVerticalDragCancel: d.cancel,
        child: header,
      );
    }
    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: title,
      onDismiss: onClose,
      child: Glass(
        radius: Corners.sheet,
        level: GlassLevel.raised,
        child: LayoutBuilder(
          builder: (context, c) {
            final body = Padding(padding: const EdgeInsets.fromLTRB(Gap.x6, 0, Gap.x6, Gap.x6), child: child);
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [header, if (c.hasBoundedHeight) Flexible(child: body) else body],
            );
          },
        ),
      ),
    );
  }
}

/// Sheet drag motion (T-030, D-006). Tuned on the phone later; keep the numbers here.
abstract final class SheetMotion {
  /// Close on release when the fling down is at least this fast (dp/s, Flutter BottomSheet value).
  /// An upward fling this fast cancels a close.
  static const flingClose = 700.0;

  /// Snap back: underdamped spring. From rest it starts slow, is fast in the middle and ends slow,
  /// with one small overshoot (about 4 %) and settles in about 300 ms. It keeps the release speed.
  static final snap = SpringDescription.withDampingRatio(mass: 1, stiffness: 400, ratio: 0.72);

  /// Drag close: the slide starts at the finger speed (at least [exitMinSpeed]) and speeds up.
  static const exitAccel = 5000.0, exitMinSpeed = 800.0;

  /// Upward rubber band: the sheet can move at most this far above its rest place.
  static const bandLimit = Gap.x8, bandK = 0.55;

  /// Squash and stretch by speed (same idea as the pill highlight): max 2.5 %, full at about 2000 dp/s.
  static const maxStretch = 0.025, stretchPerSpeed = 0.0000125;

  /// Map tap: the finger moved less than the touch slop and lifted before the long-press time.
  static const tapSlop = kTouchSlop, tapTime = kLongPressTimeout;

  /// Drag offset (dp, + = down) for a raw finger offset: down is 1:1, up has resistance.
  static double band(double raw) => raw >= 0 ? raw : -bandLimit * (1 - 1 / (1 - raw * bandK / bandLimit));

  /// Inverse of [band]: a sheet caught mid-motion keeps its place under the finger.
  static double unband(double y) {
    if (y >= 0) return y;
    final f = math.min(-y / bandLimit, 0.999);
    return -bandLimit / bandK * (1 / (1 - f) - 1);
  }

  /// Close on release? Drag down >= min(1/3 screen, 1/2 sheet), or a fast fling down; a fast fling up cancels.
  static bool closes({required double offset, required double velocity, required double screen, required double sheet}) =>
      velocity >= flingClose || (offset >= math.min(screen / 3, sheet / 2) && velocity > -flingClose);
}

/// Opens a [GlassSheet] from below (SPEC §6, §8): 300 ms in, 200 ms out, easeOutCubic, transform only.
/// 8 dp from the screen edges, max width 640. No close X (T-030): drag the header down, fling it down,
/// a tap above it, Back, or the TalkBack dismiss action close it (result null).
/// Default: a clear barrier above takes every touch; a tap on it closes the sheet.
/// [passThroughTaps] (map sheets only): touches above also reach the screen below, so pans and pinches move the map;
/// a real tap (not a pan or pinch) closes the sheet and [onOutsideTap] runs, so the screen below can drop that tap.
/// The keyboard lifts the sheet (the shell itself never resizes). Reduce motion: no slide, a 120 ms glass fade.
/// [builder] gives the body; make it scrollable, it gets the free height.
Future<T?> showGlassSheet<T>(BuildContext context,
    {required String title, required WidgetBuilder builder, String closeLabel = 'Close', bool passThroughTaps = false, VoidCallback? onOutsideTap}) {
  final nav = Navigator.of(context);
  return nav.push<T>(_GlassSheetRoute<T>(
    title: title,
    closeLabel: closeLabel,
    builder: builder,
    passThroughTaps: passThroughTaps,
    onOutsideTap: onOutsideTap,
    reduce: MediaQuery.disableAnimationsOf(context),
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    themes: InheritedTheme.capture(from: context, to: nav.context),
  ));
}

class _GlassSheetRoute<T> extends PopupRoute<T> {
  _GlassSheetRoute({
    required this.title,
    required this.closeLabel,
    required this.builder,
    required this.passThroughTaps,
    required this.onOutsideTap,
    required this.reduce,
    required this.barrierLabel,
    required this.themes,
  });

  final String title, closeLabel;
  final WidgetBuilder builder;
  final VoidCallback? onOutsideTap;
  final bool reduce, passThroughTaps;
  final CapturedThemes themes;

  /// True after a drag close: the sheet's own slide moves it, the route slide stays at rest.
  bool _dragExit = false;

  @override
  final String? barrierLabel;

  @override
  Color? get barrierColor => null;

  @override
  bool get barrierDismissible => true;

  @override
  Duration get transitionDuration => reduce ? Motion.reduced : Motion.sheet;

  @override
  Duration get reverseTransitionDuration => reduce ? Motion.reduced : Motion.exit;

  // Preserve: with the system "remove animations" flag Flutter would cut the 120 ms fade to 6 ms.
  @override
  AnimationController createAnimationController() => AnimationController(
        duration: transitionDuration,
        reverseDuration: reverseTransitionDuration,
        debugLabel: debugLabel,
        vsync: navigator!,
        animationBehavior: AnimationBehavior.preserve,
      );

  // Pass-through: no dim and no block, pans and pinches reach the map, a real tap closes the sheet.
  // BlockSemantics: TalkBack stays in the sheet (as with a modal barrier). Else: the clear default barrier.
  @override
  Widget buildModalBarrier() =>
      passThroughTaps ? BlockSemantics(child: _TapCatcher(onTap: _closeByTap)) : super.buildModalBarrier();

  void _closeByTap() {
    if (!isCurrent) return;
    onOutsideTap?.call();
    navigator?.pop();
  }

  /// A drag caught the sheet while it opens: ends the route slide at once and gives the part of the
  /// screen height it still had to move, so the sheet does not jump.
  double _finishOpen() {
    final c = controller!;
    if (c.status != AnimationStatus.forward) return 0;
    final left = 1 - Motion.ease.transform(c.value);
    c.value = 1;
    return left;
  }

  /// Pops; the route stays for [d] while the sheet slides itself out.
  void _popAfterDrag(Duration d) {
    if (!reduce) {
      _dragExit = true;
      controller!.reverseDuration = d;
    }
    navigator?.pop();
  }

  @override
  Widget buildPage(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation) {
    final mq = MediaQuery.of(context);
    return themes.wrap(Padding(
      padding: EdgeInsets.fromLTRB(
        mq.padding.left + Gap.x2,
        mq.padding.top + Gap.x6,
        mq.padding.right + Gap.x2,
        math.max(mq.padding.bottom, mq.viewInsets.bottom) + Gap.x2,
      ),
      // The sheet already sits above the keyboard: its fields must not pad for it again.
      child: MediaQuery.removeViewInsets(
        context: context,
        removeBottom: true,
        child: Align(
          alignment: Alignment.bottomCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: Gap.maxContent),
            child: _DragSheet(
              route: this,
              child: (drag) => Material(
                type: MaterialType.transparency,
                child: GlassSheet(
                  title: title,
                  closeLabel: closeLabel,
                  showClose: false,
                  drag: drag,
                  onClose: () => Navigator.of(context).maybePop(),
                  child: Builder(builder: builder),
                ),
              ),
            ),
          ),
        ),
      ),
    ));
  }

  @override
  Widget buildTransitions(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation, Widget child) {
    // Reduce motion: no slide; the glass and its content fade in their own shader (no Opacity above the glass).
    if (reduce) return GlassAppear(box: animation, content: animation, blur: false, child: child);
    // Transform only (no Opacity above the glass). Same tree after a drag close (state survives).
    return SlideTransition(
      position: _dragExit
          ? const AlwaysStoppedAnimation(Offset.zero)
          : CurvedAnimation(parent: animation, curve: Motion.ease, reverseCurve: Curves.easeInCubic)
              .drive(Tween(begin: const Offset(0, 1), end: Offset.zero)),
      child: child,
    );
  }
}

/// Follows the finger on the header, snaps back on a spring, or slides out at the finger speed.
/// Every motion can be caught by a new drag. Transform only: the glass reads its moved rect in paint().
class _DragSheet extends StatefulWidget {
  const _DragSheet({required this.route, required this.child});
  final _GlassSheetRoute<dynamic> route;
  final Widget Function(SheetDrag drag) child;

  @override
  State<_DragSheet> createState() => _DragSheetState();
}

class _DragSheetState extends State<_DragSheet> with SingleTickerProviderStateMixin {
  late final AnimationController _y = AnimationController.unbounded(vsync: this);
  late final SheetDrag _drag = (start: _start, update: _update, end: _end, cancel: () => _release(0));
  double _raw = 0;
  bool _closing = false;

  bool get _reduce => widget.route.reduce;

  @override
  void dispose() {
    _y.dispose();
    super.dispose();
  }

  void _start(DragStartDetails _) {
    if (_closing) return;
    _y.stop();
    _y.value += widget.route._finishOpen() * MediaQuery.sizeOf(context).height;
    _raw = SheetMotion.unband(_y.value);
  }

  void _update(DragUpdateDetails d) {
    if (_closing) return;
    _raw += d.primaryDelta ?? d.delta.dy;
    _y.value = SheetMotion.band(_raw);
  }

  void _end(DragEndDetails d) => _release(d.velocity.pixelsPerSecond.dy);

  void _release(double v) {
    if (_closing) return;
    final box = context.findRenderObject()! as RenderBox;
    final screen = MediaQuery.sizeOf(context).height;
    final close = widget.route.isCurrent &&
        SheetMotion.closes(offset: _y.value, velocity: v, screen: screen, sheet: box.size.height);
    if (!close) {
      if (_reduce) {
        _y.value = 0;
      } else {
        _y.animateWith(SpringSimulation(SheetMotion.snap, _y.value, 0, v));
      }
      return;
    }
    _closing = true;
    if (_reduce) return widget.route._popAfterDrag(Duration.zero);
    // Slide until the sheet top reaches the screen bottom, from the finger speed, speeding up.
    final end = screen - box.localToGlobal(Offset.zero).dy;
    final d = math.max(0.0, end - _y.value), v0 = math.max(v, SheetMotion.exitMinSpeed), a = SheetMotion.exitAccel;
    final t = (-v0 + math.sqrt(v0 * v0 + 2 * a * d)) / a;
    _y.animateWith(GravitySimulation(a, _y.value, end, v0));
    widget.route._popAfterDrag(Duration(microseconds: (t * 1e6).round()));
  }

  @override
  Widget build(BuildContext context) {
    final child = widget.child(_drag);
    return AnimatedBuilder(
      animation: _y,
      child: child,
      builder: (_, child) {
        final speed = _y.isAnimating ? _y.velocity.abs() : 0.0;
        // Slight squash and stretch by speed (the pill's distortion): taller and narrower while it moves.
        // Anchored at the top: the header stays under a finger that catches it (the body trails).
        final s = _reduce ? 0.0 : (speed * SheetMotion.stretchPerSpeed).clamp(0.0, SheetMotion.maxStretch);
        return Transform(
          alignment: Alignment.topCenter,
          transform: Matrix4.diagonal3Values(1 - s / 2, 1 + s, 1)..setTranslationRaw(0, _y.value, 0),
          child: child,
        );
      },
    );
  }
}

/// Sees every pointer above the sheet but never takes it (the screen below gets it too).
/// One finger, moved less than the touch slop, up before the long-press time = a tap.
class _TapCatcher extends StatefulWidget {
  const _TapCatcher({required this.onTap});
  final VoidCallback onTap;

  @override
  State<_TapCatcher> createState() => _TapCatcherState();
}

class _TapCatcherState extends State<_TapCatcher> {
  final _down = <int>{};
  int? _tap;
  Offset _at = Offset.zero;
  Duration _t0 = Duration.zero;

  @override
  Widget build(BuildContext context) => Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (e) {
          _down.add(e.pointer);
          // A second finger (pinch) ends the tap.
          _tap = _down.length == 1 ? e.pointer : null;
          _at = e.position;
          _t0 = e.timeStamp;
        },
        onPointerMove: (e) {
          if (e.pointer == _tap && (e.position - _at).distance > SheetMotion.tapSlop) _tap = null;
        },
        onPointerUp: (e) {
          _down.remove(e.pointer);
          final tap = e.pointer == _tap && e.timeStamp - _t0 < SheetMotion.tapTime;
          _tap = null;
          if (tap) widget.onTap();
        },
        onPointerCancel: (e) {
          _down.remove(e.pointer);
          _tap = null;
        },
        child: const SizedBox.expand(),
      );
}
