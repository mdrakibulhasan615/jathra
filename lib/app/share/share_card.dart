import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../data/country_centers.dart';
import '../../data/place_status.dart';
import '../../data/stats.dart';
import '../../data/world_shapes.dart';
import '../../design/design.dart';
import '../map/peak_layer.dart' show MapPeak;
import '../map/peak_pin_style.dart';
import '../map/status_colors.dart' show Status;
import '../quick_pick/quick_pick_page.dart' show statusLabel;
import '../stats/stats_tab_view.dart' show splitNumeral;

/// Shareable map image (GEO-04), dark glass look (T-026). Fixed size and palette, so the PNG
/// is the same on every phone. No app name (D14 open).
/// No Glass or BackdropFilter here: `toImage` does not render them. The panel is painted.
class ShareCard extends StatelessWidget {
  const ShareCard({
    super.key,
    required this.shapes,
    required this.statuses,
    required this.text,
    this.shown = const {Status.been, Status.lived, Status.wishlist},
    this.centers = const {},
    this.peaks = const [],
  });

  /// Peak pins on the map image (T-039): already filtered by the share choice.
  final List<MapPeak> peaks;

  /// Logical size. The capture scales it (1080 px wide = pixel ratio 3; 1080 x 1350).
  static const size = Size(360, 450);

  final WorldShapes shapes;
  final Map<String, PlaceStatus> statuses;
  final StatsText text;

  /// Dot position for a marked country with an empty or missing shape (for example Malta).
  final Map<String, CountryCenter> centers;

  /// Statuses in the key row (T-027). [statuses] holds only these.
  final Set<Status> shown;

  @override
  Widget build(BuildContext context) {
    final (pHead, pTail) = splitNumeral(text.percent);
    final (cHead, cTail) = splitNumeral(text.countries);
    final (kHead, kTail) = splitNumeral(text.continents);
    final keys = [
      for (final s in const [Status.been, Status.lived, Status.wishlist])
        if (shown.contains(s)) _Key(s.toPlaceStatus()),
    ];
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
          // Square, opaque corners: the PNG has no transparent edge on light chat backgrounds.
          child: Material(
            color: Palette.bg,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: Gap.x6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Gap.x6),
                    child: NumeralBlock(label: 'My world', head: pHead, tail: pTail, caption: 'of the world'),
                  ),
                  const Spacer(),
                  // Equirectangular, lat 84 to -56: 360 x 140 degrees = full card width. Water = card bg.
                  SizedBox(
                    width: size.width,
                    height: size.width * 140 / 360,
                    child: CustomPaint(painter: WorldPainter(shapes: shapes, statuses: statuses, centers: centers, peaks: peaks)),
                  ),
                  const Spacer(),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Gap.x6),
                    child: _Panel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: NumeralBlock(label: 'Countries', head: cHead, tail: cTail, style: TextStyles.numeralLg)),
                              const SizedBox(width: Gap.x4),
                              Expanded(child: NumeralBlock(label: 'Continents', head: kHead, tail: kTail, style: TextStyles.numeralLg)),
                            ],
                          ),
                          if (keys.isNotEmpty) ...[
                            const SizedBox(height: Gap.x3),
                            // Scale down, never overflow (fixed card width, any font).
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Row(spacing: Gap.x4, children: keys),
                            ),
                          ],
                        ],
                      ),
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

/// Painted "frosted" panel: r28, white 10% -> 6% (top highlight), hairline rim. Opaque card below.
class _Panel extends StatelessWidget {
  const _Panel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(Corners.card),
      border: Border.all(color: Palette.rim, width: Line.hairline),
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Palette.fillSecondary, Palette.fillHover],
      ),
    ),
    child: Padding(padding: const EdgeInsets.all(Gap.x4), child: child),
  );
}

/// Legend key: status icon + label (status never by colour alone).
class _Key extends StatelessWidget {
  const _Key(this.status);

  final PlaceStatus status;

  @override
  Widget build(BuildContext context) {
    final style = _style(status);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(style.icon, size: IconSize.sm, color: style.color0),
        const SizedBox(width: Gap.x1),
        Text(statusLabel(status), style: TextStyles.chip.copyWith(color: Palette.ink2)),
      ],
    );
  }
}

StatusStyle _style(PlaceStatus s) => StatusStyle.of(StatusKind.values.byName(s.name));

/// World map in the status colours. Shape units: 0.1 degrees; lat 84 to -56 fills the height.
class WorldPainter extends CustomPainter {
  WorldPainter({required this.shapes, required this.statuses, this.centers = const {}, this.peaks = const []});

  /// Peak pins, drawn after the dots. No clusters: at card size they are specks.
  final List<MapPeak> peaks;

  /// Card pins are the map pins at this scale (the world is 360 dp wide here).
  static const pinScale = 0.45;

  final WorldShapes shapes;
  final Map<String, PlaceStatus> statuses;

  /// Dot position for a marked country with no drawn shape.
  final Map<String, CountryCenter> centers;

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

  /// A marked country whose box is under this (dp) also gets a dot, so Malta or Singapore show.
  /// At 1080 px wide: 5 dp = 15 px. The dot is 3 dp + 1 dp dark ring (MapFill dot, card scale).
  static const dotMaxSide = 5.0, _dotRadius = 3.0, _dotRing = 1.0;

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
      ..strokeWidth = Line.border
      ..color = Palette.bg;
    final land = Paint()..color = Palette.mapLand;
    final dots = <(Offset, Color)>[];
    final paths = _paths(shapes);
    for (final e in paths.entries) {
      final p = e.value.transform(m.storage);
      final s = statuses[e.key] ?? PlaceStatus.unmarked;
      if (s == PlaceStatus.unmarked) {
        canvas.drawPath(p, land);
      } else {
        // Plain solid tint: a pattern does not read at card size (T-026).
        final color = _style(s).color0;
        canvas.drawPath(p, Paint()..color = color);
        final b = p.getBounds();
        if (!b.isEmpty && b.longestSide < dotMaxSide) dots.add((b.center, color));
      }
      canvas.drawPath(p, border);
    }
    // No drawn shape (empty or missing, for example Malta): the dot goes on the centre.
    for (final MapEntry(key: iso3, value: s) in statuses.entries) {
      final c = centers[iso3];
      if (s == PlaceStatus.unmarked || c == null) continue;
      if (paths[iso3]?.getBounds().isEmpty == false) continue;
      dots.add((Offset((c.lon * 10 + 1800) * sx, (840 - c.lat * 10) * sy), _style(s).color0));
    }
    // Dots last, so no neighbour fill covers them.
    final ring = Paint()..color = MapFill.dotStrokeColor;
    for (final (c, color) in dots) {
      canvas.drawCircle(c, _dotRadius + _dotRing, ring);
      canvas.drawCircle(c, _dotRadius, Paint()..color = color);
    }
    _paintPeaks(canvas, sx, sy);
  }

  void _paintPeaks(Canvas canvas, double sx, double sy) {
    // Plain first, climbed last: the climbed pins stay on top.
    for (final kind in PinKind.values) {
      final w = PeakPin.size(kind) * pinScale;
      for (final p in peaks) {
        if (p.kind != kind) continue;
        PeakPin.paint(canvas, Offset((p.lon * 10 + 1800) * sx, (840 - p.lat * 10) * sy), w, kind, scale: pinScale);
      }
    }
  }

  @override
  bool shouldRepaint(WorldPainter old) =>
      old.shapes != shapes || old.statuses != statuses || old.centers != centers || old.peaks != peaks;
}
