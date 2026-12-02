import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show FrameTiming;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

import '../design/design.dart';
import 'area_credit.dart';
import 'area_view_controller.dart';
import 'frame_stats.dart';
import 'hatch_tile.dart';
import 'm0_probes.dart';
import 'map_probe.dart';
import 'status_colors.dart';

/// Debug page for T-003. Map on top, controls and numbers below. Strings are test text only.
class MapTestPage extends StatefulWidget {
  const MapTestPage({super.key, required this.probes, this.areas});

  final Map<MapProviderKind, MapProbe Function()> probes;

  /// Area view (MapLibre only). null = no Areas controls.
  final AreaViewController? areas;

  @override
  State<MapTestPage> createState() => _MapTestPageState();
}

class _MapTestPageState extends State<MapTestPage> {
  static const _labels = {
    MapProviderKind.mapbox: 'Mapbox',
    MapProviderKind.maplibre: 'MapLibre',
  };
  static const _cycle = [
    Status.unmarked,
    Status.been,
    Status.lived,
    Status.wishlist,
  ];
  static const _names = {
    Status.been: 'Been',
    Status.lived: 'Lived',
    Status.wishlist: 'Wishlist',
    Status.unmarked: 'Not visited',
  };
  static const _window = 600; // frames kept

  MapProviderKind? _kind;
  MapProbe? _probe;
  StreamSubscription<String>? _tapSub;
  StreamSubscription<AreaTap>? _areaSub;
  final _pinnedScroll = ScrollController();
  bool _globe = true;
  String? _areaIso; // null = Country view
  bool _lastApprox = false;
  final _status = <String, Status>{}; // countries
  final _areaStatus = <String, Status>{};
  String? _lastTap;
  final _raster = <double>[];
  FrameStats _stats = FrameStats(const []);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addTimingsCallback(_onTimings);
    _areaSub = widget.areas?.onAreaTap.listen(_onAreaTap);
    final first = MapProviderKind.values.where(widget.probes.containsKey);
    if (first.isNotEmpty) _select(first.first);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeTimingsCallback(_onTimings);
    _tapSub?.cancel();
    _areaSub?.cancel();
    _pinnedScroll.dispose();
    _probe?.dispose();
    super.dispose();
  }

  void _onTimings(List<FrameTiming> t) {
    _raster.addAll(t.map((e) => e.rasterDuration.inMicroseconds / 1000));
    if (_raster.length > _window) {
      _raster.removeRange(0, _raster.length - _window);
    }
    if (mounted) setState(() => _stats = FrameStats(_raster));
  }

  // MapLibre is flat only.
  bool get _canGlobe => _kind != MapProviderKind.maplibre;

  void _select(MapProviderKind k) {
    if (k == _kind) return;
    if (_areaIso != null) widget.areas?.showAreas(null);
    _areaIso = null;
    _lastApprox = false;
    _tapSub?.cancel();
    _probe?.dispose();
    final p = widget.probes[k]!();
    _tapSub = p.onCountryTap.listen(_onTap);
    setState(() {
      _kind = k;
      _probe = p;
      _status.clear();
      _areaStatus.clear();
      _lastTap = null;
      _raster.clear();
      _stats = FrameStats(const []);
    });
    p.setProjection(_globe && k != MapProviderKind.maplibre);
    // The controls above the provider row change; show them from the top.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_pinnedScroll.hasClients) _pinnedScroll.jumpTo(0);
    });
  }

  void _setGlobe(bool g) {
    if (g == _globe) return;
    setState(() => _globe = g);
    _probe?.setProjection(g);
  }

  Status _advance(Map<String, Status> m, String id) {
    final cur = m[id] ?? Status.unmarked;
    return m[id] = _cycle[(_cycle.indexOf(cur) + 1) % _cycle.length];
  }

  void _onTap(String iso3) {
    setState(() {
      final next = _advance(_status, iso3);
      _lastTap = '$iso3: ${_names[next]}';
      _lastApprox = false;
    });
    _probe?.setStatuses(Map.of(_status));
  }

  void _onAreaTap(AreaTap t) {
    if (_areaIso == null) return;
    late Status next;
    setState(() {
      next = _advance(_areaStatus, t.id);
      _lastTap = '${t.name}: ${_names[next]}';
      _lastApprox = t.approximate;
    });
    widget.areas?.setAreaStatus(t.id, next);
  }

  // Country | Areas switch. Areas needs MapLibre.
  void _setAreas(String? iso3) {
    if (iso3 == _areaIso) return;
    setState(() {
      _areaIso = iso3;
      _lastTap = null;
      _lastApprox = false;
    });
    widget.areas?.showAreas(iso3);
  }

  void _showCredit() => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => const _CreditSheet(),
  );

  void _toggleTheme(BuildContext btn) {
    final box = btn.findRenderObject() as RenderBox?;
    final centre = box == null || !box.attached
        ? MediaQuery.sizeOf(btn).center(Offset.zero)
        : box.localToGlobal(box.size.center(Offset.zero));
    final dark = Theme.brightnessOf(btn) == Brightness.dark;
    ShatterTransition.maybeOf(btn)
        ?.switchTo(dark ? ThemeMode.light : ThemeMode.dark, centre);
  }

  Widget _choice(
    String label,
    bool on,
    VoidCallback? onTap, {
    IconData? icon,
  }) => Semantics(
    container: true,
    selected: on,
    child: AppButton(
      label: label,
      icon: icon,
      variant: on ? AppButtonVariant.primary : AppButtonVariant.secondary,
      onPressed: onTap,
    ),
  );

  Widget _areaControls() {
    final maplibre = _kind == MapProviderKind.maplibre;
    return Wrap(
      spacing: Space.s8,
      runSpacing: Space.s8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (!maplibre)
          _choice(
            'Areas: MapLibre only',
            false,
            null,
            icon: Icons.layers_outlined,
          )
        else ...[
          _choice(
            'Country',
            _areaIso == null,
            () => _setAreas(null),
            icon: Icons.public_rounded,
          ),
          _choice(
            'Areas',
            _areaIso != null,
            () => _setAreas(_areaIso ?? 'MYS'),
            icon: Icons.layers_outlined,
          ),
          if (_areaIso != null) ...[
            _choice('Malaysia', _areaIso == 'MYS', () => _setAreas('MYS')),
            _choice('Brunei', _areaIso == 'BRN', () => _setAreas('BRN')),
          ],
        ],
        IconButton(
          tooltip: 'Data credits',
          icon: const Icon(Icons.info_outline_rounded),
          constraints: const BoxConstraints.tightFor(
            width: Space.minTapTarget,
            height: Space.minTapTarget,
          ),
          onPressed: _showCredit,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final pad = Space.screenPadding(MediaQuery.sizeOf(context).width);
    final dark = c.brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Map test (M0)'),
        automaticallyImplyLeading: false,
        leadingWidth: Space.minTapTarget + 8,
        leading: IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          icon: const Icon(Icons.arrow_back_rounded),
          constraints: const BoxConstraints.tightFor(
            width: Space.minTapTarget,
            height: Space.minTapTarget,
          ),
          onPressed: () => Navigator.maybePop(context),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (_probe != null)
              ValueListenableBuilder<String?>(
                valueListenable: _probe!.error,
                builder: (_, msg, _) =>
                    msg == null ? const SizedBox.shrink() : _ErrorBanner(msg),
              ),
            Expanded(
              child: ColoredBox(
                color: c.surface,
                child:
                    _probe?.build(context) ??
                    Center(
                      child: Padding(
                        padding: EdgeInsets.all(pad),
                        child: Text(
                          'No map provider is connected yet.',
                          textAlign: TextAlign.center,
                          style: AppType.body.copyWith(color: c.textMuted),
                        ),
                      ),
                    ),
              ),
            ),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * .5,
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: c.background,
                  border: Border(top: BorderSide(color: c.outline)),
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: Space.maxContentWidth,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Pinned: the first row never scrolls away.
                        ConstrainedBox(
                          // Very large text: the row scrolls inside 35% of the screen, not past the cap.
                          // The details area below keeps at least 120 dp.
                          constraints: BoxConstraints(
                            maxHeight: math.max(
                              MediaQuery.sizeOf(context).height * .5 - 120,
                              MediaQuery.sizeOf(context).height * .25,
                            ),
                          ),
                          child: SingleChildScrollView(
                            controller: _pinnedScroll,
                            padding: EdgeInsets.fromLTRB(
                              pad,
                              pad,
                              pad,
                              Space.s8,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (widget.areas != null) ...[
                                  _areaControls(),
                                  const SizedBox(height: Space.s8),
                                ],
                                Wrap(
                                  spacing: Space.s8,
                                  runSpacing: Space.s8,
                                  children: [
                                    if (widget.probes.length > 1)
                                      for (final k in MapProviderKind.values)
                                        if (widget.probes.containsKey(k))
                                          _choice(
                                            _labels[k]!,
                                            k == _kind,
                                            () => _select(k),
                                          ),
                                    _choice(
                                      _canGlobe
                                          ? 'Globe'
                                          : 'Globe: Mapbox only',
                                      _globe && _canGlobe,
                                      _canGlobe ? () => _setGlobe(true) : null,
                                      icon: Icons.public_rounded,
                                    ),
                                    _choice(
                                      'Flat',
                                      !_globe || !_canGlobe,
                                      () => _setGlobe(false),
                                      icon: Icons.map_outlined,
                                    ),
                                    Builder(
                                      builder: (btn) => AppButton(
                                        label: dark
                                            ? 'Theme: Dark'
                                            : 'Theme: Light',
                                        icon: dark
                                            ? Icons.dark_mode_rounded
                                            : Icons.light_mode_rounded,
                                        variant: AppButtonVariant.secondary,
                                        onPressed:
                                            ShatterTransition.maybeOf(btn) ==
                                                null
                                            ? null
                                            : () => _toggleTheme(btn),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        Flexible(
                          child: SingleChildScrollView(
                            padding: EdgeInsets.fromLTRB(
                              pad,
                              Space.s8,
                              pad,
                              pad,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _areaIso == null
                                      ? 'Tap a country to change its status'
                                      : 'Tap an area to change its status',
                                  style: AppType.label.copyWith(
                                    color: c.textMuted,
                                  ),
                                ),
                                const SizedBox(height: Space.s8),
                                Wrap(
                                  spacing: Space.s8,
                                  runSpacing: Space.s8,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    for (final s in Status.values)
                                      StatusChip(
                                        status: s.kind,
                                        label: _names[s]!,
                                      ),
                                    if (_areaIso != null)
                                      const _NoteChip(
                                        label: 'Approximate',
                                        leading: HatchSwatch(),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: Space.s16),
                                _StatsPanel(
                                  stats: _stats,
                                  lastTap: _lastTap,
                                  approximate: _lastApprox,
                                  areaStats: _areaIso == null
                                      ? null
                                      : widget.areas?.loadStats,
                                ),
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
          ],
        ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner(this.message);
  final String message;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Semantics(
      liveRegion: true,
      container: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(Space.s12),
        decoration: BoxDecoration(
          color: Color.alphaBlend(c.error.withValues(alpha: .12), c.surface),
          border: Border(bottom: BorderSide(color: c.error, width: 2)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.error_outline_rounded,
              size: Space.iconSize,
              color: c.error,
            ),
            const SizedBox(width: Space.s12),
            Expanded(
              child: Text(message, style: AppType.body.copyWith(color: c.text)),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatsPanel extends StatelessWidget {
  const _StatsPanel({
    required this.stats,
    required this.lastTap,
    this.approximate = false,
    this.areaStats,
  });
  final FrameStats stats;
  final String? lastTap;
  final bool approximate;
  final ValueListenable<AreaLoadStats?>? areaStats;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final num = AppType.label.copyWith(
      color: c.text,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    String ms(double v) => '${v.toStringAsFixed(1)} ms';
    return AppCard(
      title: 'Raster time, last ${stats.count} frames',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'p50 ${ms(stats.p50)}   p90 ${ms(stats.p90)}   p99 ${ms(stats.p99)}',
            style: num,
          ),
          const SizedBox(height: Space.s4),
          Text(
            'Janky: ${stats.over16} over 16.7 ms, ${stats.over8} over 8.3 ms',
            style: num,
          ),
          const SizedBox(height: Space.s4),
          if (areaStats != null)
            ValueListenableBuilder<AreaLoadStats?>(
              valueListenable: areaStats!,
              builder: (_, s, _) => Padding(
                padding: const EdgeInsets.only(bottom: Space.s4),
                child: Text(
                  s == null
                      ? 'Area load: waiting'
                      : 'Area load: ${s.loadMs} ms, GeoJSON ${s.geoJsonMs} ms, add ${s.addMs} ms, ${s.count} shapes',
                  style: num,
                ),
              ),
            ),
          Text('Last tap: ${lastTap ?? 'none'}', style: num),
          if (approximate) ...[
            const SizedBox(height: Space.s8),
            const _NoteChip(
              label: 'Approximate shape',
              leading: Icon(Icons.texture_rounded, size: Space.chipIconSize),
            ),
          ],
        ],
      ),
    );
  }
}

/// Neutral chip with an icon or swatch. Not a status.
class _NoteChip extends StatelessWidget {
  const _NoteChip({required this.label, required this.leading});
  final String label;
  final Widget leading;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Semantics(
      label: label,
      excludeSemantics: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: 32),
        padding: const EdgeInsets.symmetric(
          horizontal: Space.s12,
          vertical: Space.s4,
        ),
        decoration: ShapeDecoration(
          color: c.surface,
          shape: StadiumBorder(side: BorderSide(color: c.outlineStrong)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconTheme(
              data: IconThemeData(color: c.outlineStrong),
              child: leading,
            ),
            const SizedBox(width: Space.s4),
            Flexible(
              child: Text(label, style: AppType.label.copyWith(color: c.text)),
            ),
          ],
        ),
      ),
    );
  }
}

class _CreditSheet extends StatelessWidget {
  const _CreditSheet();

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return SafeArea(
      // Scrolls: the credit text from SOURCES.json is long on small screens.
      child: SingleChildScrollView(
        padding: EdgeInsets.all(
          Space.screenPadding(MediaQuery.sizeOf(context).width),
        ),
        child: Semantics(
          container: true,
          label: 'Data credits',
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Data credits',
                style: AppType.label.copyWith(color: c.textMuted),
              ),
              const SizedBox(height: Space.s8),
              FutureBuilder<String>(
                future: areaCreditText,
                builder: (_, s) => Text(
                  s.data ?? areaCredit,
                  style: AppType.body.copyWith(color: c.text),
                ),
              ),
              const SizedBox(height: Space.s16),
              Align(
                alignment: Alignment.centerRight,
                child: AppButton(
                  label: 'Close',
                  variant: AppButtonVariant.text,
                  onPressed: () => Navigator.maybePop(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
