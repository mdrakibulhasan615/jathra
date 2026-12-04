import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

import '../../design/design.dart';
import 'hatch_tile.dart';

/// Map tab view (T-023, SPEC §7). No logic: the caller wires every callback.
/// - Top left: glass legend (status colour + map pattern + word).
/// - Right column, 16 dp from the edge, 12 dp gaps: search, map choice, locate, zoom capsule.
/// - Banners: left of the column, on the same bottom line.
/// - The column bottom sits 16 dp above a clear 24 dp strip for the map attribution, which sits
///   directly above the bottom pill (the shell draws the pill).
class MapTabView extends StatelessWidget {
  const MapTabView({
    super.key,
    required this.mapSlot,
    required this.globe,
    required this.onMapChoice,
    this.onSearch,
    this.onZoomIn,
    this.onZoomOut,
    this.error,
    this.note,
    this.banner,
  });

  final Widget mapSlot;

  /// True while the globe shows. Sets the map choice label.
  final ValueListenable<bool> globe;

  /// Map choice button. Until T-024 (map style sheet) it switches flat map / globe.
  final VoidCallback onMapChoice;

  /// Opens country search. Null: no search button.
  final VoidCallback? onSearch;

  /// Zoom capsule. Null: that half shows disabled.
  final VoidCallback? onZoomIn, onZoomOut;

  final ValueListenable<String?>? error;
  final ValueListenable<String?>? note;

  /// Back-up banner slot (T-021).
  final Widget? banner;

  /// Attribution strip above the pill: kept clear for the map logo and credits.
  static const attributionStrip = Gap.x6;

  /// Distance from the screen bottom to the bottom of the buttons and banners.
  static double controlsBottom(BuildContext context) =>
      MediaQuery.paddingOf(context).bottom + Gap.x4 + BottomPill.heightOf(context) + attributionStrip + Gap.x4;

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    final banners = [
      if (error != null) _MessageBanner(error!),
      if (note != null) _MessageBanner(note!),
      ?banner,
    ];
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(child: mapSlot),
        // Hidden at once off the map tab (no Opacity above glass); the shell dim fades over it.
        // maintainState keeps a closed banner closed.
        Visibility(
          visible: MapChrome.visibleOf(context),
          maintainState: true,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              pad.left + Gap.edge,
              pad.top + Gap.x2,
              pad.right + Gap.edge,
              controlsBottom(context),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const MapLegend(),
                      const SizedBox(height: Gap.x3),
                      // At 200% text the banners scroll inside the free height; they never cover the legend.
                      Expanded(
                        child: Align(
                          alignment: Alignment.bottomLeft,
                          child: banners.isEmpty
                              ? null
                              : SingleChildScrollView(
                                  reverse: true,
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: banners,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: Gap.x3),
                Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (onSearch != null) ...[
                      RoundMapButton(icon: Ph.magnifyingGlass, label: 'Search countries', onTap: onSearch),
                      const SizedBox(height: Gap.x3),
                    ],
                    ValueListenableBuilder<bool>(
                      valueListenable: globe,
                      builder: (_, g, _) => RoundMapButton(
                        icon: Ph.stack,
                        label: g ? 'Map style, globe' : 'Map style, flat map',
                        onTap: onMapChoice,
                      ),
                    ),
                    const SizedBox(height: Gap.x3),
                    // Disabled until a location ticket (developer answer Q1, T-023): no location package yet.
                    const RoundMapButton(icon: Ph.crosshair, label: 'Locate, not available yet', onTap: null),
                    const SizedBox(height: Gap.x3),
                    ZoomCapsule(onIn: onZoomIn, onOut: onZoomOut),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Tells the map tab if its controls (legend, buttons, banners) show. Off the map tab only the
/// dimmed map shows behind Stats and Settings, so its controls do not clutter or overlap them.
class MapChrome extends InheritedWidget {
  const MapChrome({super.key, required this.visible, required super.child});
  final bool visible;

  /// True when no shell is above (tests, single screens).
  static bool visibleOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<MapChrome>()?.visible ?? true;

  @override
  bool updateShouldNotify(MapChrome old) => old.visible != visible;
}

/// Glass legend: one compact chip per status (pattern swatch + word). The map pattern is the
/// second cue next to colour (SPEC §2); the swatch uses the high-zoom map tint.
class MapLegend extends StatelessWidget {
  const MapLegend({super.key});

  static const _items = [(StatusKind.been, 'Been'), (StatusKind.lived, 'Lived'), (StatusKind.wishlist, 'Wishlist')];

  @override
  Widget build(BuildContext context) {
    final sw = IconSize.scaled(context, IconSize.sm);
    return Semantics(
      container: true,
      label: 'Map legend: Been, solid blue. Lived, green with lines. Wishlist, orange with dots.',
      excludeSemantics: true,
      child: Glass(
        radius: Corners.lg,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Gap.x3, vertical: Gap.x2),
          child: Wrap(
            spacing: Gap.x3,
            runSpacing: Gap.x1,
            children: [
              for (final (k, word) in _items)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: Gap.x1),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CustomPaint(size: Size.square(sw), painter: _Swatch(k)),
                      const SizedBox(width: Gap.x2 - 2),
                      Text(word, style: TextStyles.chip.copyWith(color: Palette.ink2)),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Swatch extends CustomPainter {
  const _Swatch(this.kind);
  final StatusKind kind;

  @override
  void paint(Canvas canvas, Size size) {
    final style = StatusStyle.of(kind);
    final c = style.color0;
    final r = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(Corners.xs / 2));
    canvas.drawRRect(r, Paint()..color = c.withValues(alpha: MapFill.tintHigh(kind)));
    canvas.save();
    canvas.clipRRect(r);
    final line = c.withValues(alpha: MapFill.pattern);
    switch (style.pattern) {
      case StatusPattern.hatch:
        paintHatch(canvas, size, line, stroke: size.width / 12, gap: size.width / 3);
      case StatusPattern.dots:
        paintDots(canvas, size, line, radius: size.width * 0.12);
      case StatusPattern.solid || StatusPattern.none:
        break;
    }
    canvas.restore();
    canvas.drawRRect(
      r.deflate(Line.hairline / 2),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = Line.hairline
        ..color = c,
    );
  }

  @override
  bool shouldRepaint(_Swatch old) => old.kind != kind;
}

/// Error or note from the map session as a [GlassBanner]. Close hides this message until it changes.
class _MessageBanner extends StatefulWidget {
  const _MessageBanner(this.source);
  final ValueListenable<String?> source;

  @override
  State<_MessageBanner> createState() => _MessageBannerState();
}

class _MessageBannerState extends State<_MessageBanner> {
  String? _dismissed;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String?>(
    valueListenable: widget.source,
    builder: (_, msg, _) => msg == null || msg == _dismissed
        ? const SizedBox.shrink()
        // Top gap only when shown: a hidden banner takes no space (and no map drags).
        : Padding(
            padding: const EdgeInsets.only(top: Gap.x2),
            child: GlassBanner(title: msg, closeLabel: 'Close message', onClose: () => setState(() => _dismissed = msg)),
          ),
  );
}
