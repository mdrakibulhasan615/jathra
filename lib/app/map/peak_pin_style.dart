import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../design/design.dart';

/// How a peak pin looks (T-039): a solid mountain triangle. State = colour and size:
/// not climbed = small grey, wishlist = amber, climbed = Been blue, largest.
/// Same constants feed the MapLibre symbol images, the dropdown glyphs and the share card.
enum PinKind { notClimbed, wishlist, climbed }

abstract final class PeakPin {
  /// Triangle width (dp) per kind.
  static double size(PinKind k) => switch (k) {
    PinKind.notClimbed => 29.0,
    PinKind.wishlist => 29.0,
    PinKind.climbed => 29.0,
  };

  static Color color(PinKind k) => switch (k) {
    PinKind.notClimbed => Palette.ink2,
    PinKind.wishlist => Palette.wishlist,
    PinKind.climbed => Palette.been,
  };

  /// Thin dark outline: keeps every colour readable on light green land and on the dark ocean.
  static const rim = Palette.bg;
  static const rimWidth = 1.2;

  /// Cluster = bigger grey triangle, same style as a pin. Width (dp) by point count: 2+, 10+, 100+.
  static const clusterFill = Palette.ink2;
  static const clusterSteps = [(2, 33.0), (10, 38.0), (100, 44.0)];
  static String clusterImageId(int step) => 'peak-cluster-$step';

  /// Cluster only below this zoom (maxzoom of the cluster); above it every peak is a pin.
  static const clusterMaxZoom = 6;
  static const clusterRadiusPx = 40;

  /// Pin hit target for taps (px): query the map with this box around the tap, not the small triangle.
  static const hitBox = 24.0;

  /// Style image id of a kind (MapLibre symbol layer).
  static String imageId(PinKind k) => 'peak-${k.name}';

  /// Triangle (width [w]) centred at [c]: fill + dark rim. [scale] shrinks the rim with the size.
  static void paint(Canvas canvas, Offset c, double w, PinKind k, {double scale = 1, Color? fill}) {
    final h = w * 0.88;
    final path = Path()
      ..moveTo(c.dx, c.dy - h * 0.55)
      ..lineTo(c.dx + w / 2, c.dy + h * 0.45)
      ..lineTo(c.dx - w / 2, c.dy + h * 0.45)
      ..close();
    canvas.drawPath(path, Paint()..color = fill ?? color(k));
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = rimWidth * scale
        ..color = rim,
    );
  }

  /// PNG of one kind for the map style, drawn at [ratio] x (register with the same pixelRatio).
  static Future<Uint8List> png(PinKind k, {double ratio = 3, double? width, Color? fill}) async {
    final w = width ?? size(k);
    final box = (w + rimWidth * 2) * ratio;
    final px = box.ceil();
    final rec = ui.PictureRecorder();
    final canvas = Canvas(rec)..scale(ratio);
    paint(canvas, Offset(px / ratio / 2, px / ratio / 2), w, k, fill: fill);
    final pic = rec.endRecording();
    final img = await pic.toImage(px, px);
    pic.dispose();
    try {
      final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
      return Uint8List.sublistView(bytes!);
    } finally {
      img.dispose();
    }
  }
}

/// One pin as a small glyph (dropdown rows, preview card). Painted, no assets.
class PinGlyph extends StatelessWidget {
  const PinGlyph(this.kind, {super.key, this.size = IconSize.lg});
  final PinKind kind;
  final double size;

  @override
  Widget build(BuildContext context) =>
      ExcludeSemantics(child: CustomPaint(size: Size.square(IconSize.scaled(context, size, max: 1.3)), painter: _PinPainter(kind)));
}

class _PinPainter extends CustomPainter {
  const _PinPainter(this.kind);
  final PinKind kind;

  @override
  // Real map size x0.56 (T-039: smaller rows glyphs).
  void paint(Canvas canvas, Size size) => PeakPin.paint(canvas, size.center(Offset.zero), PeakPin.size(kind) * 0.56, kind);

  @override
  bool shouldRepaint(_PinPainter old) => old.kind != kind;
}
