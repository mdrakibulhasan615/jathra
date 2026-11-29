import 'dart:async';
import 'dart:ui' show FrameTiming;

import 'package:material_ui/material_ui.dart';

import '../design/design.dart';
import 'frame_stats.dart';
import 'm0_probes.dart';
import 'map_probe.dart';
import 'status_colors.dart';

/// Debug page for T-003. Map on top, controls and numbers below. Strings are test text only.
class MapTestPage extends StatefulWidget {
  const MapTestPage({super.key, required this.probes});

  final Map<MapProviderKind, MapProbe Function()> probes;

  @override
  State<MapTestPage> createState() => _MapTestPageState();
}

class _MapTestPageState extends State<MapTestPage> {
  static const _labels = {MapProviderKind.mapbox: 'Mapbox', MapProviderKind.maplibre: 'MapLibre'};
  static const _cycle = [Status.unmarked, Status.been, Status.lived, Status.wishlist];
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
  bool _globe = true;
  final _status = <String, Status>{};
  String? _lastTap;
  final _raster = <double>[];
  FrameStats _stats = FrameStats(const []);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addTimingsCallback(_onTimings);
    final first = MapProviderKind.values.where(widget.probes.containsKey);
    if (first.isNotEmpty) _select(first.first);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeTimingsCallback(_onTimings);
    _tapSub?.cancel();
    _probe?.dispose();
    super.dispose();
  }

  void _onTimings(List<FrameTiming> t) {
    _raster.addAll(t.map((e) => e.rasterDuration.inMicroseconds / 1000));
    if (_raster.length > _window) _raster.removeRange(0, _raster.length - _window);
    if (mounted) setState(() => _stats = FrameStats(_raster));
  }

  // MapLibre is flat only.
  bool get _canGlobe => _kind != MapProviderKind.maplibre;

  void _select(MapProviderKind k) {
    if (k == _kind) return;
    _tapSub?.cancel();
    _probe?.dispose();
    final p = widget.probes[k]!();
    _tapSub = p.onCountryTap.listen(_onTap);
    setState(() {
      _kind = k;
      _probe = p;
      _status.clear();
      _lastTap = null;
      _raster.clear();
      _stats = FrameStats(const []);
    });
    p.setProjection(_globe && k != MapProviderKind.maplibre);
  }

  void _setGlobe(bool g) {
    if (g == _globe) return;
    setState(() => _globe = g);
    _probe?.setProjection(g);
  }

  void _onTap(String iso3) {
    final cur = _status[iso3] ?? Status.unmarked;
    final next = _cycle[(_cycle.indexOf(cur) + 1) % _cycle.length];
    setState(() {
      _status[iso3] = next;
      _lastTap = '$iso3: ${_names[next]}';
    });
    _probe?.setStatus(iso3, next);
  }

  void _toggleTheme(BuildContext btn) {
    final box = btn.findRenderObject() as RenderBox?;
    final centre = box == null || !box.attached
        ? MediaQuery.sizeOf(btn).center(Offset.zero)
        : box.localToGlobal(box.size.center(Offset.zero));
    final dark = Theme.brightnessOf(btn) == Brightness.dark;
    ShatterTransition.maybeOf(btn)?.switchTo(dark ? ThemeMode.light : ThemeMode.dark, centre);
  }

  Widget _choice(String label, bool on, VoidCallback? onTap, {IconData? icon}) => Semantics(
        container: true,
        selected: on,
        child: AppButton(
          label: label,
          icon: icon,
          variant: on ? AppButtonVariant.primary : AppButtonVariant.secondary,
          onPressed: onTap,
        ),
      );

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
              width: Space.minTapTarget, height: Space.minTapTarget),
          onPressed: () => Navigator.maybePop(context),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (_probe != null)
              ValueListenableBuilder<String?>(
                valueListenable: _probe!.error,
                builder: (_, msg, _) => msg == null ? const SizedBox.shrink() : _ErrorBanner(msg),
              ),
            Expanded(
              child: ColoredBox(
                color: c.surface,
                child: _probe?.build(context) ??
                    Center(
                      child: Padding(
                        padding: EdgeInsets.all(pad),
                        child: Text('No map provider is connected yet.',
                            textAlign: TextAlign.center,
                            style: AppType.body.copyWith(color: c.textMuted)),
                      ),
                    ),
              ),
            ),
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .5),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: c.background,
                  border: Border(top: BorderSide(color: c.outline)),
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: Space.maxContentWidth),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Pinned: the first row never scrolls away.
                        Padding(
                          padding: EdgeInsets.fromLTRB(pad, pad, pad, Space.s8),
                          child: Wrap(spacing: Space.s8, runSpacing: Space.s8, children: [
                            if (widget.probes.length > 1)
                              for (final k in MapProviderKind.values)
                                if (widget.probes.containsKey(k))
                                  _choice(_labels[k]!, k == _kind, () => _select(k)),
                            _choice(_canGlobe ? 'Globe' : 'Globe: Mapbox only', _globe && _canGlobe,
                                _canGlobe ? () => _setGlobe(true) : null,
                                icon: Icons.public_rounded),
                            _choice('Flat', !_globe || !_canGlobe,() => _setGlobe(false), icon: Icons.map_outlined),
                            Builder(
                              builder: (btn) => AppButton(
                                label: dark ? 'Theme: Dark' : 'Theme: Light',
                                icon: dark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                                variant: AppButtonVariant.secondary,
                                onPressed: ShatterTransition.maybeOf(btn) == null
                                    ? null
                                    : () => _toggleTheme(btn),
                              ),
                            ),
                          ]),
                        ),
                        Flexible(
                          child: SingleChildScrollView(
                            padding: EdgeInsets.fromLTRB(pad, Space.s8, pad, pad),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Tap a country to change its status',
                                    style: AppType.label.copyWith(color: c.textMuted)),
                                const SizedBox(height: Space.s8),
                                Wrap(spacing: Space.s8, runSpacing: Space.s8, children: [
                                  for (final s in Status.values)
                                    StatusChip(status: s.kind, label: _names[s]!),
                                ]),
                                const SizedBox(height: Space.s16),
                                _StatsPanel(stats: _stats, lastTap: _lastTap),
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
            Icon(Icons.error_outline_rounded, size: Space.iconSize, color: c.error),
            const SizedBox(width: Space.s12),
            Expanded(child: Text(message, style: AppType.body.copyWith(color: c.text))),
          ],
        ),
      ),
    );
  }
}

class _StatsPanel extends StatelessWidget {
  const _StatsPanel({required this.stats, required this.lastTap});
  final FrameStats stats;
  final String? lastTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final num = AppType.label.copyWith(
        color: c.text, fontFeatures: const [FontFeature.tabularFigures()]);
    String ms(double v) => '${v.toStringAsFixed(1)} ms';
    return AppCard(
      title: 'Raster time, last ${stats.count} frames',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('p50 ${ms(stats.p50)}   p90 ${ms(stats.p90)}   p99 ${ms(stats.p99)}', style: num),
          const SizedBox(height: Space.s4),
          Text('Janky: ${stats.over16} over 16.7 ms, ${stats.over8} over 8.3 ms', style: num),
          const SizedBox(height: Space.s4),
          Text('Last tap: ${lastTap ?? 'none'}', style: num),
        ],
      ),
    );
  }
}
