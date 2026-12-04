import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../design/design.dart';

const hatchTileSize = 32;
const _gap = 8.0; // divides the tile size, so the lines join across tiles

/// Diagonal lines. Used by the map tiles and by the status chip swatch.
/// [gap] must divide the tile size, so the lines join across tiles.
void paintHatch(Canvas canvas, Size size, Color color, {double stroke = 1.5, double gap = _gap}) {
  final p = Paint()
    ..color = color
    ..strokeWidth = stroke
    ..strokeCap = StrokeCap.butt;
  canvas.save();
  canvas.clipRect(Offset.zero & size);
  // Lines x + y = i * gap. Each line runs [stroke] past the tile and one extra line sits past each
  // corner, so the butt ends and the anti-aliased rims are cut only by the clip: tiles wrap seamless.
  final h = size.height, e = stroke;
  final first = -(h / gap).ceil() - 1, last = (size.width / gap).ceil() + 1;
  for (var i = first; i <= last; i++) {
    final k = i * gap;
    canvas.drawLine(Offset(k - e, h + e), Offset(k + h + e, -e), p);
  }
  canvas.restore();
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

/// 32 px transparent tile with hatch lines in the unmarked colour (rough area shapes).
Future<ui.Image> buildHatchTile() {
  final rec = ui.PictureRecorder();
  const s = Size(32, 32);
  paintHatch(Canvas(rec), s, Palette.unmarked);
  return rec.endRecording().toImage(hatchTileSize, hatchTileSize);
}
