import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

import '../../design/design.dart';
import '../shell.dart' show Shell;
import 'map_session.dart' show MapLook;
import 'status_colors.dart' show Status;
import 'peak_filter.dart';
import 'peak_filter_dropdown.dart';
import 'peak_filter_morph.dart';
import 'status_filter_chips.dart';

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
    required this.look,
    required this.onMapChoice,
    this.shown,
    this.onToggle,
    this.onSearch,
    this.onZoomIn,
    this.onZoomOut,
    this.error,
    this.note,
    this.banner,
    this.peakFilter,
    this.onPeakFilter,
    this.peakCard,
  });

  final Widget mapSlot;

  /// The look that shows. Sets the map choice label and the green attribution.
  final ValueListenable<MapLook> look;

  /// Map choice button: opens the map style sheet (T-024).
  final VoidCallback onMapChoice;

  /// Statuses that show on the map (legend filter chips, T-027). Null: all show.
  final ValueListenable<Set<Status>>? shown;

  /// Legend chip tap: hides or shows that status. Null: the chips are display only.
  final ValueChanged<Status>? onToggle;

  static final _allShown = ValueNotifier<Set<Status>>(StatusFilterChips.all);

  /// Opens country search. Null: no search button.
  final VoidCallback? onSearch;

  /// Zoom capsule. Null: that half shows disabled.
  final VoidCallback? onZoomIn, onZoomOut;

  final ValueListenable<String?>? error;
  final ValueListenable<String?>? note;

  /// Back-up banner slot (T-021).
  final Widget? banner;

  /// Mountains button and its dropdown (T-039). Null [peakFilter]: no button (no peaks on this look).
  final ValueListenable<PeakFilter>? peakFilter;
  final ValueChanged<PeakFilter>? onPeakFilter;

  /// Peak preview card (PeakPreviewCard), shown above the bottom pill; the control column makes room.
  final Widget? peakCard;

  /// Attribution strip above the pill: kept clear for the map logo and credits.
  static const attributionStrip = Gap.x6;

  /// Data credit of the green map, in the attribution strip (CEO decision Q3, T-024).
  static const greenAttribution = 'NASA · Mapterhorn · Copernicus';

  /// Data credit of the flat map: its own style draws only Natural Earth shapes (T-025).
  static const flatAttribution = 'Natural Earth';

  static const _lookLabels = {
    MapLook.flat: 'Map style, flat map',
    MapLook.globe: 'Map style, globe',
    MapLook.green: 'Map style, green map',
  };

  /// Distance from the screen bottom to the bottom of the buttons and banners.
  static double controlsBottom(BuildContext context) =>
      MediaQuery.paddingOf(context).bottom + Gap.x4 + BottomPill.heightOf(context) + attributionStrip + Gap.x4;

  @override
  Widget build(BuildContext context) => _MenuHost(builder: _build);

  Widget _build(BuildContext context, _MenuHandle host) {
    final pad = MediaQuery.paddingOf(context);
    final banners = [
      if (error != null) _MessageBanner(error!),
      if (note != null) _MessageBanner(note!),
      ?banner,
    ];
    return Stack(
      key: host.stackKey,
      fit: StackFit.expand,
      children: [
        RepaintBoundary(child: mapSlot),
        if (MapChrome.visibleOf(context))
          Positioned(
            left: pad.left + Gap.edge,
            bottom: Shell.pillTop(context),
            height: attributionStrip,
            child: ValueListenableBuilder<MapLook>(
              valueListenable: look,
              // The globe (Mapbox) draws its own logo and attribution.
              builder: (_, l, _) => switch (l) {
                MapLook.green => const _Attribution(greenAttribution, 'Map data: NASA, Mapterhorn, Copernicus'),
                MapLook.flat => const _Attribution(flatAttribution, 'Map data: Natural Earth'),
                MapLook.globe => const SizedBox.shrink(),
              },
            ),
          ),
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
            child: Column(
              children: [
                Expanded(
                  child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ValueListenableBuilder<Set<Status>>(
                        valueListenable: shown ?? _allShown,
                        builder: (_, v, _) => MapLegend(shown: v, onToggle: onToggle),
                      ),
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
                    if (peakFilter != null) ...[
                      // While the blob shows, it replaces the button (same size, so the column holds still).
                      KeyedSubtree(
                        key: host.buttonKey,
                        child: AnimatedBuilder(
                          animation: host.anim,
                          builder: (_, _) => host.anim.isDismissed
                              ? ValueListenableBuilder<PeakFilter>(
                                  valueListenable: peakFilter!,
                                  builder: (_, v, _) => PeakFilterButton(value: v, open: false, onTap: host.toggle),
                                )
                              : const SizedBox.square(dimension: RoundMapButton.size),
                        ),
                      ),
                      const SizedBox(height: Gap.x3),
                    ],
                    ValueListenableBuilder<MapLook>(
                      valueListenable: look,
                      builder: (_, l, _) => RoundMapButton(
                        icon: Ph.stack,
                        label: _lookLabels[l]!,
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
                if (peakCard != null) ...[const SizedBox(height: Gap.x3), peakCard!],
              ],
            ),
          ),
        ),
        if (peakFilter != null && MapChrome.visibleOf(context))
          Positioned.fill(
            child: ValueListenableBuilder<PeakFilter>(
              valueListenable: peakFilter!,
              builder: (_, v, _) => PeakFilterMorph(
                anim: host.anim,
                from: host.from,
                bounds: host.bounds,
                bottomInset: controlsBottom(context),
                value: v,
                icon: Ph.mountains,
                active: v != PeakFilter.none,
                onClose: host.toggle,
                onSelect: (f) {
                  host.toggle();
                  onPeakFilter?.call(f);
                },
              ),
            ),
          ),
      ],
    );
  }
}

/// What the Mountains menu needs from its host: the button key, the morph animation, the measured rects.
class _MenuHandle {
  _MenuHandle(this.buttonKey, this.stackKey, this.anim, this.toggle, this.fromOf, this.boundsOf);
  final GlobalKey buttonKey, stackKey;
  final Animation<double> anim;
  final VoidCallback toggle;
  final Rect Function() fromOf;
  final Size Function() boundsOf;
  Rect get from => fromOf();
  Size get bounds => boundsOf();
}

/// Owns the morph animation of the Mountains menu (~260 ms, reversible) and measures the button.
/// The button rect is read in the overlay stack's own coordinates, so no ancestor offset can shift the panel.
class _MenuHost extends StatefulWidget {
  const _MenuHost({required this.builder});
  final Widget Function(BuildContext, _MenuHandle) builder;

  @override
  State<_MenuHost> createState() => _MenuHostState();
}

class _MenuHostState extends State<_MenuHost> with SingleTickerProviderStateMixin {
  final _button = GlobalKey(), _stack = GlobalKey();
  late final _c = AnimationController(vsync: this);
  late final _handle = _MenuHandle(_button, _stack, _c, _toggle, () => _from, () => _bounds);
  Rect _from = Rect.zero;
  Size _bounds = Size.zero;

  void _toggle() {
    if (_c.status == AnimationStatus.forward || _c.status == AnimationStatus.completed) {
      _c.reverse();
      return;
    }
    final stack = _stack.currentContext?.findRenderObject();
    final button = _button.currentContext?.findRenderObject();
    if (stack is! RenderBox || button is! RenderBox || !stack.hasSize || !button.hasSize) return;
    // setState: the morph gets the new rects with the next build.
    setState(() {
      _from = stack.globalToLocal(button.localToGlobal(Offset.zero)) & button.size;
      _bounds = stack.size;
    });
    _c.duration = MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 320);
    _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _handle);
}

/// Map credit text: one line, no tap, fixed size so it fits the 24 dp strip.
class _Attribution extends StatelessWidget {
  const _Attribution(this.text, this.label);
  final String text, label;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    excludeSemantics: true,
    child: Align(
      alignment: Alignment.centerLeft,
      child: Text(
        text,
        maxLines: 1,
        softWrap: false,
        textScaler: TextScaler.noScaling,
        style: TextStyles.label.copyWith(
          letterSpacing: 0,
          color: Palette.ink2,
          shadows: const [Shadow(color: Palette.bg, blurRadius: 4)],
        ),
      ),
    ),
  );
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

/// Glass legend: the status filter chips (T-027) on one glass panel. A tap hides or shows that
/// status on the map. The map pattern in each swatch is the second cue next to colour (SPEC §2).
class MapLegend extends StatelessWidget {
  const MapLegend({super.key, required this.shown, required this.onToggle});

  final Set<Status> shown;
  final ValueChanged<Status>? onToggle;

  // A group label only: each chip is its own TalkBack node (no excludeSemantics).
  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    explicitChildNodes: true,
    label: 'Map legend',
    child: Glass(
      radius: Corners.lg,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Gap.x1),
        child: StatusFilterChips(shown: shown, onToggle: onToggle),
      ),
    ),
  );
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
