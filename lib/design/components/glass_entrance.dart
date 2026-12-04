import 'package:material_ui/material_ui.dart';

import '../glass/glass.dart';
import '../tokens/glass_tokens.dart';

/// Staggered entry of glass boxes (D-006, "Admin Dashboard" reel).
/// Box [index] waits index x 80 ms. The box rises 12 dp and its glass fades in (280 ms, small overshoot);
/// its content fades in 80 ms later, from blurred to sharp. Use the index in reading order
/// (left to right, top to bottom). Runs once, when the widget first shows with tickers on
/// (a Stats tab built offstage under the map waits until the user opens it).
/// Reduce motion: no stagger, no movement, no blur; a 120 ms fade only.
/// The fade happens inside each [Glass] (see [GlassAppear]); no Opacity sits above the glass.
class GlassEntrance extends StatefulWidget {
  const GlassEntrance({super.key, required this.index, required this.child});

  static const rise = 12.0;

  final int index;
  final Widget child;

  @override
  State<GlassEntrance> createState() => _GlassEntranceState();
}

class _GlassEntranceState extends State<GlassEntrance> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this);
  // Hidden (0) until the entrance starts.
  Animation<double> _box = kAlwaysDismissedAnimation, _content = kAlwaysDismissedAnimation, _rise = kAlwaysDismissedAnimation;
  bool _reduce = false, _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // TickerMode off (hidden tab): wait. didChangeDependencies runs again when it turns on.
    if (_started || !TickerMode.valuesOf(context).enabled) return;
    _started = true;
    _reduce = MediaQuery.disableAnimationsOf(context);
    if (_reduce) {
      _c.duration = Motion.reduced;
      _box = _content = CurvedAnimation(parent: _c, curve: Curves.linear);
      _rise = const AlwaysStoppedAnimation(1);
    } else {
      final delay = Motion.stagger * widget.index;
      final total = delay + Motion.stagger + Motion.entrance;
      _c.duration = total;
      double at(Duration d) => d.inMicroseconds / total.inMicroseconds;
      final boxEnd = at(delay + Motion.entrance);
      _box = CurvedAnimation(parent: _c, curve: Interval(at(delay), boxEnd, curve: Curves.easeOut));
      _rise = CurvedAnimation(parent: _c, curve: Interval(at(delay), boxEnd, curve: Motion.entranceCurve));
      _content = CurvedAnimation(parent: _c, curve: Interval(at(delay + Motion.stagger), 1, curve: Curves.easeOut));
    }
    _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appear = GlassAppear(box: _box, content: _content, blur: !_reduce, child: widget.child);
    if (_reduce) return appear;
    // Transform only (no offscreen layer): the glass reads its moved rect in paint().
    return AnimatedBuilder(
      animation: _rise,
      builder: (_, child) => Transform.translate(offset: Offset(0, (1 - _rise.value) * GlassEntrance.rise), child: child),
      child: appear,
    );
  }
}
