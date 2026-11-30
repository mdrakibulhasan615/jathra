import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../design/design.dart';

const hatchTileSize = 32;
const _gap = 8.0; // divides the tile size, so the lines join across tiles

/// Diagonal lines. Used by the map tile and by the legend swatch.
void paintHatch(Canvas canvas, Size size, Color color, {double stroke = 1.5}) {
  final p = Paint()
    ..color = color
    ..strokeWidth = stroke
    ..strokeCap = StrokeCap.butt;
  canvas.clipRect(Offset.zero & size);
  for (var k = -size.height; k <= size.width; k += _gap) {
    canvas.drawLine(Offset(k, size.height), Offset(k + size.height, 0), p);
  }
}

/// 32 px transparent tile with hatch lines in the outlineStrong token colour.
Future<ui.Image> buildHatchTile(Brightness b) {
  final rec = ui.PictureRecorder();
  const s = Size(32, 32);
  paintHatch(Canvas(rec), s, AppColors.forBrightness(b).outlineStrong);
  return rec.endRecording().toImage(hatchTileSize, hatchTileSize);
}

/// Small legend swatch with the hatch.
class HatchSwatch extends StatelessWidget {
  const HatchSwatch({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return ExcludeSemantics(
      child: CustomPaint(
        size: const Size.square(Space.chipIconSize),
        painter: _SwatchPainter(c.outlineStrong, c.surface),
      ),
    );
  }
}

class _SwatchPainter extends CustomPainter {
  const _SwatchPainter(this.line, this.fill);
  final Color line, fill;

  @override
  void paint(Canvas canvas, Size size) {
    final r = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(Radii.sm / 2),
    );
    canvas.drawRRect(r, Paint()..color = fill);
    canvas.save();
    canvas.clipRRect(r);
    paintHatch(canvas, size, line);
    canvas.restore();
    canvas.drawRRect(
      r.deflate(.5),
      Paint()
        ..color = line
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(_SwatchPainter o) => o.line != line || o.fill != fill;
}
