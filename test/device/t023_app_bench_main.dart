// Tester harness (T-023), not a unit test. The real app (lib/main.dart) plus frame-time logs.
// Run: flutter run --profile -t test/device/t023_app_bench_main.dart --dart-define-from-file=env.local.json
// Every 5 s it prints "T23BENCH n=.. raster p50/p90/p99 .. build p90 .." for the frames of that window.
import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:summit_tracker/main.dart' as app;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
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
      debugPrint('T23BENCH n=${raster.length} raster p50 ${pct(raster, .5).toStringAsFixed(1)} '
          'p90 ${pct(raster, .9).toStringAsFixed(1)} p99 ${pct(raster, .99).toStringAsFixed(1)} build p90 ${pct(build, .9).toStringAsFixed(1)}');
    }
    raster.clear();
    build.clear();
  });
  await app.main();
}
