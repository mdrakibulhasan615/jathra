import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../data/place_status.dart';
import '../../data/stats.dart';
import '../../data/world_shapes.dart';
import '../../design/design.dart';
import '../quick_pick/quick_pick_page.dart' show statusLabel;

/// Shareable map image (GEO-04). Fixed size and fixed light palette, so the PNG is the
/// same on every phone and in dark mode. No app name (D14 open).
class ShareCard extends StatelessWidget {
  const ShareCard({super.key, required this.shapes, required this.statuses, required this.text});

  /// Logical size. The capture scales it (1080 px wide = pixel ratio 3).
  static const size = Size(360, 450);

  final WorldShapes shapes;
  final Map<String, PlaceStatus> statuses;
  final StatsText text;

  static const _c = AppColors.light;

  @override
  Widget build(BuildContext context) {
    // The card has a fixed size: the user text scale must not change the image.
    return MediaQuery.withNoTextScaling(
      child: Semantics(
        container: true,
        label: 'World map image. ${text.countries} countries, ${text.percent} of the world, '
            '${text.continents} continents.',
        excludeSemantics: true,
        child: SizedBox.fromSize(
          size: size,
          // Material: own text defaults, so the card looks the same in any parent.
          child: Material(
            color: _c.surface,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: Space.s24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Space.s24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('My world', style: AppType.label.copyWith(color: _c.textMuted)),
                        const SizedBox(height: Space.s4),
                        Text(
                          text.percent,
                          style: AppType.display.copyWith(
                            color: _c.text,
                            fontSize: 48,
                            height: 56 / 48,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        Text('of the world', style: AppType.body.copyWith(color: _c.textMuted)),
                      ],
                    ),
                  ),
                  const Spacer(),
                  // Equirectangular, lat 84 to -56: 360 x 140 degrees = full card width.
                  SizedBox(
                    width: size.width,
                    height: size.width * 140 / 360,
                    child: CustomPaint(painter: WorldPainter(shapes: shapes, statuses: statuses)),
                  ),
                  const Spacer(),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Space.s24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(child: _Figure(value: text.countries, label: 'countries')),
                            Expanded(child: _Figure(value: text.continents, label: 'continents')),
                          ],
                        ),
                        const SizedBox(height: Space.s16),
                        const Row(
                          children: [
                            _Key(PlaceStatus.been),
                            SizedBox(width: Space.s16),
                            _Key(PlaceStatus.lived),
                            SizedBox(width: Space.s16),
                            _Key(PlaceStatus.wishlist),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        value,
        style: AppType.title.copyWith(
          color: ShareCard._c.text,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
      Text(label, style: AppType.label.copyWith(color: ShareCard._c.textMuted)),
    ],
  );
}

/// Legend key: pattern swatch + icon + label (status never by colour alone).
class _Key extends StatelessWidget {
  const _Key(this.status);

  final PlaceStatus status;

  @override
  Widget build(BuildContext context) {
    final style = _style(status);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox.square(
          dimension: 16,
          child: CustomPaint(painter: _SwatchPainter(status)),
        ),
        const SizedBox(width: Space.s4),
        Icon(style.icon, size: 16, color: style.light),
        const SizedBox(width: Space.s4),
        Text(statusLabel(status), style: AppType.label.copyWith(color: ShareCard._c.text)),
      ],
    );
  }
}

StatusStyle _style(PlaceStatus s) => StatusStyle.of(StatusKind.values.byName(s.name));

/// Fills [path] (screen space) for [s]: Been solid, Lived tint + hatch, Wishlist tint + dots.
void _fillStatus(Canvas canvas, Path path, PlaceStatus s) {
  final color = _style(s).light;
  if (s == PlaceStatus.been) {
    canvas.drawPath(path, Paint()..color = color);
    return;
  }
  canvas.drawPath(path, Paint()..color = Color.alphaBlend(color.withValues(alpha: .22), Colors.white));
  final b = path.getBounds();
  canvas.save();
  canvas.clipPath(path);
  final ink = Paint()..color = color;
  const step = 4.0;
  if (s == PlaceStatus.lived) {
    ink
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;
    // 45-degree lines x + y = k on a fixed screen grid, so neighbours line up.
    for (var k = ((b.left + b.top) / step).floorToDouble() * step; k <= b.right + b.bottom; k += step) {
      canvas.drawLine(Offset(k - b.bottom, b.bottom), Offset(k - b.top, b.top), ink);
    }
  } else {
    for (var y = (b.top / step).floorToDouble() * step; y <= b.bottom + step; y += step) {
      final shift = (y / step).round().isEven ? 0.0 : step / 2;
      for (var x = (b.left / step).floorToDouble() * step + shift; x <= b.right + step; x += step) {
        canvas.drawCircle(Offset(x, y), 1.1, ink);
      }
    }
  }
  canvas.restore();
}

class _SwatchPainter extends CustomPainter {
  const _SwatchPainter(this.status);

  final PlaceStatus status;

  @override
  void paint(Canvas canvas, Size size) {
    final r = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(3));
    _fillStatus(canvas, Path()..addRRect(r), status);
    canvas.drawRRect(
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = _style(status).light,
    );
  }

  @override
  bool shouldRepaint(_SwatchPainter old) => old.status != status;
}

/// World map in the status colours. Shape units: 0.1 degrees; lat 84 to -56 fills the height.
class WorldPainter extends CustomPainter {
  WorldPainter({required this.shapes, required this.statuses});

  final WorldShapes shapes;
  final Map<String, PlaceStatus> statuses;

  /// One path set per shape set (not per paint). Holes: even-odd fill.
  static final _cache = Expando<Map<String, Path>>();

  static Map<String, Path> _paths(WorldShapes shapes) => _cache[shapes] ??= {
    for (final e in shapes.entries)
      if (e.value.isNotEmpty) e.key: _path(e.value),
  };

  static Path _path(List<Int32List> rings) {
    final p = Path()..fillType = PathFillType.evenOdd;
    for (final r in rings) {
      if (r.length < 6) continue;
      p.moveTo(r[0].toDouble(), -r[1].toDouble());
      for (var i = 2; i + 1 < r.length; i += 2) {
        p.lineTo(r[i].toDouble(), -r[i + 1].toDouble());
      }
      p.close();
    }
    return p;
  }

  static const _land = Color(0xFFD5DAE1); // AppColors.light.outline: neutral unmarked land

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final sx = size.width / 3600, sy = size.height / 1400;
    // Shape (x, -y) -> screen: x from -1800, y from -840 (lat 84).
    final m = Matrix4.identity()
      ..translateByDouble(1800 * sx, 840 * sy, 0, 1)
      ..scaleByDouble(sx, sy, 1, 1);
    final border = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = .5
      ..color = Colors.white;
    final land = Paint()..color = _land;
    for (final e in _paths(shapes).entries) {
      final p = e.value.transform(m.storage);
      final s = statuses[e.key] ?? PlaceStatus.unmarked;
      if (s == PlaceStatus.unmarked) {
        canvas.drawPath(p, land);
      } else {
        _fillStatus(canvas, p, s);
      }
      canvas.drawPath(p, border);
    }
  }

  @override
  bool shouldRepaint(WorldPainter old) => old.shapes != shapes || old.statuses != statuses;
}
