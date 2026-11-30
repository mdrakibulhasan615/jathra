import 'dart:math' as math;
import 'dart:ui' show FrameTiming;

import 'package:material_ui/material_ui.dart';

import '../../design/design.dart';
import '../frame_stats.dart';
import 'route3d_controller.dart';

/// Debug page for T-005. Map on top, controls and numbers below. Strings are test text only.
class Route3dPage extends StatefulWidget {
  const Route3dPage({super.key, required this.controller});
  final Route3dController controller;

  @override
  State<Route3dPage> createState() => _Route3dPageState();
}

class _Route3dPageState extends State<Route3dPage> {
  static const _window = 600;

  bool _terrain = true;
  double _exaggeration = 1.5;
  double _pitch = 60;
  final _raster = <double>[];
  final _ui = <double>[];
  FrameStats _rasterStats = FrameStats(const []);
  FrameStats _uiStats = FrameStats(const []);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addTimingsCallback(_onTimings);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeTimingsCallback(_onTimings);
    widget.controller.dispose();
    super.dispose();
  }

  void _onTimings(List<FrameTiming> t) {
    _raster.addAll(t.map((e) => e.rasterDuration.inMicroseconds / 1000));
    _ui.addAll(t.map((e) => e.buildDuration.inMicroseconds / 1000));
    for (final l in [_raster, _ui]) {
      if (l.length > _window) l.removeRange(0, l.length - _window);
    }
    if (mounted) {
      setState(() {
        _rasterStats = FrameStats(_raster);
        _uiStats = FrameStats(_ui);
      });
    }
  }

  void _clear() => setState(() {
    _raster.clear();
    _ui.clear();
    _rasterStats = FrameStats(const []);
    _uiStats = FrameStats(const []);
  });

  void _toggleTheme(BuildContext btn) {
    final box = btn.findRenderObject() as RenderBox?;
    final centre = box == null || !box.attached
        ? MediaQuery.sizeOf(btn).center(Offset.zero)
        : box.localToGlobal(box.size.center(Offset.zero));
    final dark = Theme.brightnessOf(btn) == Brightness.dark;
    ShatterTransition.maybeOf(btn)
        ?.switchTo(dark ? ThemeMode.light : ThemeMode.dark, centre);
  }

  @override
  Widget build(BuildContext context) {
    final ctl = widget.controller;
    final c = AppColors.of(context);
    final pad = Space.screenPadding(MediaQuery.sizeOf(context).width);
    final h = MediaQuery.sizeOf(context).height;
    final dark = c.brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        title: const Text('3D route (M0)'),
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
            ValueListenableBuilder<String?>(
              valueListenable: ctl.error,
              builder: (_, msg, _) => msg == null
                  ? const SizedBox.shrink()
                  : _Banner(msg, error: true),
            ),
            ValueListenableBuilder<String?>(
              valueListenable: ctl.note,
              builder: (_, msg, _) =>
                  msg == null ? const SizedBox.shrink() : _Banner(msg),
            ),
            Expanded(
              child: ColoredBox(
                color: c.surface,
                child: RepaintBoundary(child: ctl.buildMap(context)),
              ),
            ),
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: h * .5),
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
                        // Pinned: route, replay, stop and theme stay reachable.
                        // Very large text: scrolls inside its cap; the lower area keeps 120 dp.
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxHeight: math.max(h * .5 - 120, h * .25),
                          ),
                          child: SingleChildScrollView(
                            padding: EdgeInsets.fromLTRB(
                              pad,
                              pad,
                              pad,
                              Space.s8,
                            ),
                            child: ListenableBuilder(
                              listenable: Listenable.merge([
                                ctl.routes,
                                ctl.selectedRouteId,
                              ]),
                              builder: (_, _) => Wrap(
                                spacing: Space.s8,
                                runSpacing: Space.s8,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  if (ctl.routes.value.isEmpty)
                                    Text(
                                      'Loading routes',
                                      style: AppType.label.copyWith(
                                        color: c.textMuted,
                                      ),
                                    ),
                                  for (final r in ctl.routes.value)
                                    Semantics(
                                      container: true,
                                      selected:
                                          r.id == ctl.selectedRouteId.value,
                                      child: AppButton(
                                        label: r.title,
                                        variant:
                                            r.id == ctl.selectedRouteId.value
                                            ? AppButtonVariant.primary
                                            : AppButtonVariant.secondary,
                                        onPressed: () => ctl.selectRoute(r.id),
                                      ),
                                    ),
                                  ValueListenableBuilder<bool>(
                                    valueListenable: ctl.replaying,
                                    builder: (_, on, _) => on
                                        ? AppButton(
                                            label: 'Stop',
                                            icon: Icons.stop_rounded,
                                            variant: AppButtonVariant.secondary,
                                            onPressed: ctl.stop,
                                          )
                                        : AppButton(
                                            label: 'Replay',
                                            icon: Icons.play_arrow_rounded,
                                            onPressed: ctl.replay,
                                          ),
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
                                          ShatterTransition.maybeOf(btn) == null
                                          ? null
                                          : () => _toggleTheme(btn),
                                    ),
                                  ),
                                ],
                              ),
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
                                _SwitchRow(
                                  label: 'Terrain',
                                  value: _terrain,
                                  onChanged: (v) {
                                    setState(() => _terrain = v);
                                    ctl.setTerrain(v);
                                  },
                                ),
                                _SliderRow(
                                  label: 'Exaggeration',
                                  valueText:
                                      '${_exaggeration.toStringAsFixed(1)}x',
                                  value: _exaggeration,
                                  min: .5,
                                  max: 3,
                                  divisions: 25,
                                  onChanged: (v) {
                                    setState(() => _exaggeration = v);
                                    ctl.setExaggeration(v);
                                  },
                                ),
                                _SliderRow(
                                  label: 'Pitch',
                                  valueText: '${_pitch.round()}°',
                                  value: _pitch,
                                  min: 0,
                                  max: 75,
                                  divisions: 15,
                                  onChanged: (v) {
                                    setState(() => _pitch = v);
                                    ctl.setPitch(v);
                                  },
                                ),
                                const SizedBox(height: Space.s8),
                                const _Legend(),
                                const SizedBox(height: Space.s16),
                                _StatsCard(
                                  raster: _rasterStats,
                                  ui: _uiStats,
                                  onClear: _clear,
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

class _Banner extends StatelessWidget {
  const _Banner(this.message, {this.error = false});
  final String message;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final tone = error ? c.error : c.outlineStrong;
    return Semantics(
      liveRegion: true,
      container: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(Space.s12),
        decoration: BoxDecoration(
          color: Color.alphaBlend(tone.withValues(alpha: .12), c.surface),
          border: Border(bottom: BorderSide(color: tone, width: 2)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              error ? Icons.error_outline_rounded : Icons.info_outline_rounded,
              size: Space.iconSize,
              color: tone,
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

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: Space.minTapTarget),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: AppType.body.copyWith(color: c.text)),
          ),
          Switch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.label,
    required this.valueText,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.onChanged,
  });
  final String label, valueText;
  final double value, min, max;
  final int divisions;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('$label $valueText', style: AppType.body.copyWith(color: c.text)),
        Slider(
          value: value,
          min: min,
          max: max,
          divisions: divisions,
          label: valueText,
          semanticFormatterCallback: (_) => '$label $valueText',
          onChanged: onChanged,
        ),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    final b = Theme.brightnessOf(context);
    final c = AppColors.of(context);
    final arc = StatusStyle.of(StatusKind.wishlist).color(b);
    final hike = StatusStyle.of(StatusKind.been).color(b);
    final stop = StatusStyle.of(StatusKind.lived).color(b);
    Widget item(Widget mark, String text) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        const SizedBox(width: Space.s8),
        Flexible(
          child: Text(text, style: AppType.label.copyWith(color: c.text)),
        ),
      ],
    );
    Widget line(Color col, {bool dashed = false}) => CustomPaint(
      size: const Size(32, 4),
      painter: _LinePainter(col, dashed),
    );
    return Semantics(
      container: true,
      label: 'Legend: flight arc dashed, hike line solid, stops dots',
      child: ExcludeSemantics(
        child: Wrap(
          spacing: Space.s16,
          runSpacing: Space.s8,
          children: [
            item(line(arc, dashed: true), 'Flight arc'),
            item(line(hike), 'Hike'),
            item(
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: stop,
                  shape: BoxShape.circle,
                  border: Border.all(color: c.surface, width: 2),
                ),
              ),
              'Stop',
            ),
          ],
        ),
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  const _LinePainter(this.color, this.dashed);
  final Color color;
  final bool dashed;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = size.height
      ..strokeCap = StrokeCap.round;
    final y = size.height / 2;
    if (!dashed) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
      return;
    }
    for (var x = 0.0; x < size.width; x += 10) {
      canvas.drawLine(Offset(x, y), Offset(math.min(x + 5, size.width), y), p);
    }
  }

  @override
  bool shouldRepaint(_LinePainter o) => o.color != color || o.dashed != dashed;
}

class _StatsCard extends StatelessWidget {
  const _StatsCard({
    required this.raster,
    required this.ui,
    required this.onClear,
  });
  final FrameStats raster, ui;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final num = AppType.label.copyWith(
      color: c.text,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    String ms(double v) => '${v.toStringAsFixed(1)} ms';
    Widget rows(String name, FrameStats s) => Padding(
      padding: const EdgeInsets.only(bottom: Space.s8),
      child: Text(
        '$name, last ${s.count} frames\n'
        'p50 ${ms(s.p50)}   p90 ${ms(s.p90)}   p99 ${ms(s.p99)}\n'
        'Janky: ${s.over16} over 16.7 ms, ${s.over8} over 8.3 ms',
        style: num,
      ),
    );
    return AppCard(
      title: 'Frame time',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          rows('Raster', raster),
          rows('UI thread', ui),
          AppButton(
            label: 'Clear stats',
            variant: AppButtonVariant.text,
            onPressed: onClear,
          ),
        ],
      ),
    );
  }
}
