// Tester harness (T-022), not a unit test. Glass over the live MapLibre map; logs frame times.
// Run: flutter run --profile -t test/device/t022_glass_bench_main.dart  (add --dart-define=NOGLASS=true for a baseline)
// Every 5 s it prints "T22BENCH n=.. raster p50/p90/p99 .. build p90 .." for the frames of that window.
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/design/design.dart';
import 'package:summit_tracker/app/map/maplibre_probe.dart';

const _noGlass = bool.fromEnvironment('NOGLASS');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await loadGlass();
  final raster = <double>[], build = <double>[];
  SchedulerBinding.instance.addTimingsCallback((List<FrameTiming> ts) {
    for (final f in ts) {
      raster.add(f.rasterDuration.inMicroseconds / 1000);
      build.add(f.buildDuration.inMicroseconds / 1000);
    }
  });
  double pct(List<double> v, double p) => (v.toList()..sort())[((v.length - 1) * p).round()];
  Stream<void>.periodic(const Duration(seconds: 5)).listen((_) {
    if (raster.length >= 30) {
      debugPrint('T22BENCH glass=${!_noGlass} frosted=$useFrosted n=${raster.length} raster p50 ${pct(raster, .5).toStringAsFixed(1)} '
          'p90 ${pct(raster, .9).toStringAsFixed(1)} p99 ${pct(raster, .99).toStringAsFixed(1)} build p90 ${pct(build, .9).toStringAsFixed(1)}');
    }
    raster.clear();
    build.clear();
  });
  runApp(_Bench());
}

class _Bench extends StatefulWidget {
  @override
  State<_Bench> createState() => _BenchState();
}

class _BenchState extends State<_Bench> {
  final _map = MapLibreProbe();
  int _tab = 0;

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
        theme: buildTheme(),
        // Same as MainApp (lib/main.dart): no stretch overscroll.
        scrollBehavior: const MaterialScrollBehavior().copyWith(overscroll: false, physics: const ClampingScrollPhysics()),
        home: Scaffold(
          body: Builder(
            builder: (c) => Stack(children: [
              Positioned.fill(child: _map.build(c)),
              if (!_noGlass)
                BackdropGroup(
                  child: SafeArea(
                    child: Stack(children: [
                      // Tab 2 = Stats-like scroll of glass cards (Column in a scroll view, no per-item RepaintBoundary).
                      if (_tab == 1)
                        Positioned.fill(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
                            child: Column(children: [
                              for (var i = 0; i < 10; i++)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: GlassCard(child: NumeralBlock(label: 'Countries visited', head: '${12 + i}', tail: ' of 197', caption: 'Card $i')),
                                ),
                            ]),
                          ),
                        ),
                      if (_tab != 1)
                      Positioned(
                        left: 16,
                        right: 16,
                        top: 8,
                        child: GlassCard(
                          onOpen: () {},
                          openLabel: 'Open stats',
                          child: const NumeralBlock(label: 'Countries visited', head: '12', tail: ' of 197', caption: '6.1% of the world'),
                        ),
                      ),
                      if (_tab != 1)
                      Positioned(
                        right: 16,
                        bottom: 120,
                        child: Column(children: [
                          RoundMapButton(icon: Ph.magnifyingGlass, label: 'Search countries', onTap: () {}),
                          const SizedBox(height: 12),
                          RoundMapButton(icon: Ph.mapTrifold, label: 'Map style', onTap: () {}),
                          const SizedBox(height: 12),
                          ZoomCapsule(onIn: () {}, onOut: () {}),
                        ]),
                      ),
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 16,
                        child: Center(child: BottomPill(index: _tab, onChanged: (i) => setState(() => _tab = i))),
                      ),
                    ]),
                  ),
                ),
            ]),
          ),
        ),
      );
}
