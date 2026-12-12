// T-036: cost of the Jathra rank read the Mountain page does per load (rankedPeaks world, full list).
// Prints ms; asserts a loose bound only (host VM, in-memory DB; phone is slower).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:summit_tracker/data/db/app_db.dart';
import 'package:summit_tracker/data/peaks_ref.dart';
import 'package:summit_tracker/data/peaks_repository.dart';

void main() {
  test('rankedPeaks(world) on real asset: time per call', () async {
    final db = AppDb.memory();
    addTearDown(db.close);
    expect(await PeaksRef.load(db, assetJson: File('assets/geo/peaks.v1.json').readAsStringSync()), isTrue);
    final repo = DriftPeaksRepository(db);
    final first = Stopwatch()..start();
    final world = await repo.rankedPeaks(const PeakScope.world());
    first.stop();
    expect(world, isNotEmpty);
    const runs = 10;
    final sw = Stopwatch()..start();
    for (var i = 0; i < runs; i++) {
      await repo.rankedPeaks(const PeakScope.world());
    }
    sw.stop();
    final avg = sw.elapsedMicroseconds / runs / 1000;
    // ignore: avoid_print
    print('T036_BENCH rows=${world.length} first=${first.elapsedMilliseconds}ms avg=${avg.toStringAsFixed(1)}ms');
    expect(avg, lessThan(2000));
  });
}
