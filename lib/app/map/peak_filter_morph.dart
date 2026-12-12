import 'package:material_ui/material_ui.dart';

import '../../design/design.dart';
import 'peak_filter.dart';
import 'peak_filter_dropdown.dart';

/// The Mountains menu as one blob (T-039). The button circle stays where it is (its icon stays).
/// Phase 1 (first 45% of [anim]): a pill, same height as the button, grows LEFT from the button.
/// Phase 2: the body drops DOWN from the pill. The body ends left of the button column, so the buttons
/// below (layers, locate, zoom) stay uncovered. Rows fade in at the end.
/// [anim] 0..1 (the host owns the controller, ~320 ms, reverse = close). [from] = button rect in this
/// widget's own coordinates (measured by the host), [bounds] = this widget's size.
/// Glass rule: no Opacity above the glass; label and rows fade inside it. Reduce motion: the host sets
/// a zero duration, so the menu appears and goes at once.
class PeakFilterMorph extends StatefulWidget {
  const PeakFilterMorph({
    super.key,
    required this.anim,
    required this.from,
    required this.bounds,
    required this.bottomInset,
    required this.value,
    required this.icon,
    required this.active,
    required this.onSelect,
    required this.onClose,
  });

  final Animation<double> anim;
  final Rect from;
  final Size bounds;
  final double bottomInset;
  final PeakFilter value;
  final IconData icon;
  final bool active;
  final ValueChanged<PeakFilter> onSelect;
  final VoidCallback onClose;

  static const phaseSplit = 0.45;

  /// Clear space between the body and the button column.
  static const bodyGap = Gap.x3;

  /// End shapes for a button at [from], inside [safe]. Header pill: from the left edge of the body to
  /// the button's right edge, button height. Body: below the pill, right edge = button's left edge,
  /// width [w] (less near the left edge of the screen), height [h] (less if it would pass [safe]).
  static (Rect header, Rect body) layout(Rect from, Rect safe, double w, double h) {
    final bodyRight = from.left - bodyGap;
    final left = (bodyRight - w) < safe.left ? safe.left : bodyRight - w;
    final header = Rect.fromLTRB(left, from.top, from.right, from.bottom);
    final room = (safe.bottom - from.bottom).clamp(0.0, double.infinity);
    final body = Rect.fromLTWH(left, from.bottom, bodyRight - left, h < room ? h : room);
    return (header, body);
  }

  @override
  State<PeakFilterMorph> createState() => _PeakFilterMorphState();
}

class _PeakFilterMorphState extends State<PeakFilterMorph> {
  final _rows = GlobalKey();
  double? _h; // natural height of the rows (grows with the text scale)

  void _measure() {
    final h = _rows.currentContext?.size?.height;
    if (mounted && h != null && (_h == null || (_h! - h).abs() > 0.5)) setState(() => _h = h);
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.anim,
    builder: (context, _) {
      final v = widget.anim.value;
      if (v == 0) return const SizedBox.shrink();
      WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
      final pad = MediaQuery.paddingOf(context);
      final from = widget.from;
      final safe = Rect.fromLTRB(
        pad.left + Gap.x2,
        pad.top + Gap.x2,
        widget.bounds.width - pad.right - Gap.x2,
        widget.bounds.height - widget.bottomInset,
      );
      final (header, body) = PeakFilterMorph.layout(
        from,
        safe,
        PeakFilterMenu.width,
        _h ?? (PeakFilter.values.length * Gap.tap + 2 * Gap.x1),
      );
      const split = PeakFilterMorph.phaseSplit;
      final p1 = Curves.easeOut.transform((v / split).clamp(0.0, 1.0));
      final p2 = Curves.easeOut.transform(((v - split) / (1 - split)).clamp(0.0, 1.0));
      final fade = ((v - 0.8) / 0.2).clamp(0.0, 1.0);
      final pill = Rect.fromLTRB(from.left + (header.left - from.left) * p1, header.top, header.right, header.bottom);
      final box = Rect.fromLTRB(pill.left, pill.top, pill.right, pill.bottom + body.height * p2);
      final bar = from.height;
      final bodyW = body.width;
      return Stack(
        children: [
          // Tap outside closes. Opaque: the map does not pan under an open menu.
          Positioned.fill(child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: widget.onClose)),
          // One glass shape: the bar and the body share the left edge; an L silhouette (the clip) leaves the
          // buttons below the mountain button uncovered. The rim of the clipped edges is drawn here.
          Positioned.fromRect(
            rect: box,
            child: Semantics(
              container: true,
              explicitChildNodes: true,
              label: 'Mountains on the map',
              child: CustomPaint(
                foregroundPainter: _LRim(bar, from.width + PeakFilterMorph.bodyGap),
                child: ClipPath(
                  clipper: _LClip(bar, from.width + PeakFilterMorph.bodyGap),
                  child: Glass(
                    radius: (box.height / 2 < Corners.lg ? box.height / 2 : Corners.lg),
                    level: GlassLevel.raised,
                    child: Stack(
                      children: [
                        // Rows are laid out at full size and clipped by the growing shape.
                        Positioned(
                          left: 0,
                          top: bar,
                          width: bodyW,
                          bottom: 0,
                          child: ClipRect(
                            child: IgnorePointer(
                              ignoring: v < 0.95,
                              child: OverflowBox(
                                alignment: Alignment.topLeft,
                                minWidth: bodyW,
                                maxWidth: bodyW,
                                minHeight: 0,
                                maxHeight: double.infinity,
                                child: Opacity(
                                  opacity: fade,
                                  alwaysIncludeSemantics: true,
                                  child: KeyedSubtree(
                                    key: _rows,
                                    child: PeakFilterRows(value: widget.value, onSelect: widget.onSelect),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        // Bar: label on the left, the button icon at the right end (the button circle).
                        Positioned(
                          left: 0,
                          right: 0,
                          top: 0,
                          height: bar,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: widget.onClose,
                            child: Semantics(
                              button: true,
                              label: 'Close mountains menu',
                              excludeSemantics: true,
                              child: Stack(
                                children: [
                                  Positioned(
                                    left: Gap.x4,
                                    top: 0,
                                    bottom: 0,
                                    child: Center(
                                      child: Opacity(
                                        opacity: fade,
                                        child: Text('Mountains', style: TextStyles.chip.copyWith(color: Palette.ink2)),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    top: 0,
                                    right: 0,
                                    width: from.width,
                                    height: from.height,
                                    child: Icon(
                                      widget.icon,
                                      size: IconSize.scaled(context, IconSize.lg, max: 1.3),
                                      color: widget.active ? Palette.been : Palette.ink,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    },
  );
}

/// The L silhouette of the menu in a box of [size]: a bar of height [bar] across the top (round ends,
/// the right end is the button circle) and a body below it that ends [notch] short of the right edge.
/// While there is no body yet it is just the pill.
Path _lPath(Size size, double bar, double notch) {
  final w = size.width, h = size.height;
  final bodyH = h - bar;
  final rt = (bar / 2) < Corners.lg ? bar / 2 : Corners.lg;
  if (bodyH < 0.5) return Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(h / 2)));
  final half = bar / 2;
  final xr = w - notch; // right edge of the body
  final rb = Corners.lg < bodyH / 2 ? Corners.lg : bodyH / 2; // body bottom corners
  final ri = 16.0 < bodyH / 2 ? 16.0 : bodyH / 2; // inside corner fillet
  Radius r(double v) => Radius.circular(v);
  return Path()
    ..moveTo(rt, 0)
    ..lineTo(w - half, 0)
    ..arcToPoint(Offset(w - half, bar), radius: r(half))
    ..lineTo(xr + ri, bar)
    ..arcToPoint(Offset(xr, bar + ri), radius: r(ri), clockwise: false)
    ..lineTo(xr, h - rb)
    ..arcToPoint(Offset(xr - rb, h), radius: r(rb))
    ..lineTo(rb, h)
    ..arcToPoint(Offset(0, h - rb), radius: r(rb))
    ..lineTo(0, rt)
    ..arcToPoint(Offset(rt, 0), radius: r(rt))
    ..close();
}

class _LClip extends CustomClipper<Path> {
  const _LClip(this.bar, this.notch);
  final double bar, notch;
  @override
  Path getClip(Size size) => _lPath(size, bar, notch);
  @override
  bool shouldReclip(_LClip old) => old.bar != bar || old.notch != notch;
}

/// Hairline rim along the whole L (the glass only rims its own box).
class _LRim extends CustomPainter {
  const _LRim(this.bar, this.notch);
  final double bar, notch;
  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
    _lPath(size, bar, notch),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = Line.hairline
      ..color = Palette.rim,
  );
  @override
  bool shouldRepaint(_LRim old) => true;
}
