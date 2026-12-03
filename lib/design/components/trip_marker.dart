import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../glass/glass.dart';
import '../tokens/glass_tokens.dart';

/// Trip position marker (M5 trip replay, not on the map tab): navigation arrow in a 44 dp glass disc,
/// white dashed ring 12 dp outside. Not a button: it moves with the replay.
class TripMarker extends StatelessWidget {
  const TripMarker({super.key, this.heading = 0, this.label = 'Trip position'});
  static const disc = 44.0, ringPad = 12.0;

  /// Radians, 0 = north.
  final double heading;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      child: SizedBox.square(
        dimension: disc + 2 * ringPad,
        child: CustomPaint(
          painter: const DashedRing(),
          child: Center(
            child: Glass(
              radius: disc / 2,
              child: SizedBox.square(
                dimension: disc,
                // The glyph points north-west; turn it clockwise by pi/4 to point north first.
                child: Transform.rotate(
                    angle: heading + math.pi / 4, child: const Icon(Ph.navigationArrow, size: IconSize.lg, color: Palette.ink)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Dashed ring: 1 dp, 36 dashes, 50% duty, rimStrong.
class DashedRing extends CustomPainter {
  const DashedRing();

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 - 0.5;
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = Line.ring
      ..color = Palette.rimStrong;
    const dashes = 36, sweep = 2 * math.pi / dashes;
    for (var i = 0; i < dashes; i++) {
      canvas.drawArc(Rect.fromCircle(center: c, radius: r), i * sweep, sweep * 0.5, false, p);
    }
  }

  @override
  bool shouldRepaint(DashedRing old) => false;
}
