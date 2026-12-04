import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../design/design.dart';

const hatchTileSize = 32;
const _gap = 8.0; // divides the tile size, so the lines join across tiles

/// Diagonal lines. Used by the map tiles and by the legend swatch.
/// [gap] must divide the tile size, so the lines join across tiles.
void paintHatch(Canvas canvas, Size size, Color color, {double stroke = 1.5, double gap = _gap}) {
  final p = Paint()
    ..color = color
    ..strokeWidth = stroke
    ..strokeCap = StrokeCap.butt;
  canvas.clipRect(Offset.zero & size);
  for (var k = -size.height; k <= size.width; k += gap) {
    canvas.drawLine(Offset(k, size.height), Offset(k + size.height, 0), p);
  }
}

/// Dots on a staggered grid: two per tile (top-left and bottom-right quarter), so the rows offset
/// across tiles. Used by the Wishlist map tiles and the legend swatch.
void paintDots(Canvas canvas, Size size, Color color, {double? radius}) {
  final p = Paint()..color = color;
  final r = radius ?? size.width * 0.09;
  canvas.drawCircle(Offset(size.width / 4, size.height / 4), r, p);
  canvas.drawCircle(Offset(size.width * 3 / 4, size.height * 3 / 4), r, p);
}

/// Map pattern tile for a status (T-023): Lived = hatch, Wishlist = dots, in the full status colour
/// on a transparent tile (the layer sets the opacity, MapFill.pattern). [px] = tile size in pixels
/// (MapFill.tileSmall or tileLarge x device pixel ratio). Two lines and two dots per tile in both sizes.
/// Been and Unmarked have no pattern: ArgumentError.
Future<ui.Image> buildPatternTile(StatusKind k, int px) {
  final style = StatusStyle.of(k);
  if (style.pattern != StatusPattern.hatch && style.pattern != StatusPattern.dots) {
    throw ArgumentError.value(k, 'k', 'no map pattern');
  }
  final rec = ui.PictureRecorder();
  final c = Canvas(rec);
  final s = Size.square(px.toDouble());
  if (style.pattern == StatusPattern.hatch) {
    paintHatch(c, s, style.color0, stroke: px / 16, gap: px / 2);
  } else {
    paintDots(c, s, style.color0);
  }
  return rec.endRecording().toImage(px, px);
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
