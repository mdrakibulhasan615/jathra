import 'dart:async';

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/design/design.dart';
import 'package:summit_tracker/m0/frame_stats.dart';
import 'package:summit_tracker/m0/m0_probes.dart';
import 'package:summit_tracker/m0/map_probe.dart';
import 'package:summit_tracker/m0/map_test_page.dart';
import 'package:summit_tracker/m0/status_colors.dart';

class FakeProbe extends MapProbe {
  final taps = StreamController<String>.broadcast();
  final err = ValueNotifier<String?>(null);
  final calls = <String>[];

  @override
  void setProjection(bool globe) => calls.add('proj:$globe');
  @override
  void setStatuses(Map<String, Status> statuses) => calls.add(
    [for (final e in statuses.entries) '${e.key}:${e.value.name}'].join(','),
  );
  @override
  void focus(double lon, double lat, double zoom) =>
      calls.add('focus:$lon,$lat,$zoom');
  @override
  Stream<String> get onCountryTap => taps.stream;
  @override
  ValueListenable<String?> get error => err;
  @override
  Widget build(BuildContext context) =>
      const SizedBox.expand(key: Key('fake-map'));
  @override
  void dispose() => taps.close();
}

void main() {
  for (final s in Status.values) {
    for (final b in Brightness.values) {
      test('statusColor $s $b reads the T-002 token', () {
        expect(statusColor(s, b), StatusStyle.of(s.kind).color(b));
      });
    }
  }

  test('FrameStats percentiles and janky counts', () {
    final st = FrameStats([for (var i = 1; i <= 100; i++) i.toDouble()]);
    expect(st.p50, closeTo(50, 1));
    expect(st.p90, closeTo(90, 1));
    expect(st.over16, 84);
    expect(st.over8, 92);
    expect(FrameStats(const []).p99, 0);
  });

  testWidgets('page: switches, tap cycle, error banner', (t) async {
    t.view.physicalSize = const Size(360, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final fake = FakeProbe();
    await t.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        home: MapTestPage(probes: {MapProviderKind.mapbox: () => fake}),
      ),
    );
    expect(find.byKey(const Key('fake-map')), findsOneWidget);
    expect(fake.calls, ['proj:true']);
    for (final n in ['Been', 'Lived', 'Wishlist', 'Not visited']) {
      expect(find.text(n), findsOneWidget);
    }
    await t.tap(find.text('Flat'));
    expect(fake.calls.last, 'proj:false');
    fake.taps.add('MYS');
    await t.pump();
    expect(fake.calls.last, 'MYS:been');
    expect(find.text('Last tap: MYS: Been'), findsOneWidget);
    fake.err.value = 'Mapbox token is missing.';
    await t.pump();
    expect(find.text('Mapbox token is missing.'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('page: provider switch, MapLibre disables Globe', (t) async {
    t.view.physicalSize = const Size(360, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final a = FakeProbe(), b = FakeProbe();
    await t.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        home: MapTestPage(
          probes: {
            MapProviderKind.mapbox: () => a,
            MapProviderKind.maplibre: () => b,
          },
        ),
      ),
    );
    expect(find.text('Globe'), findsOneWidget);
    await t.tap(find.text('MapLibre'));
    await t.pump();
    expect(b.calls, ['proj:false']);
    expect(find.text('Globe: Mapbox only'), findsOneWidget);
    expect(find.text('Globe'), findsNothing);
    await t.tap(find.text('Mapbox'));
    await t.pump();
    expect(find.text('Globe'), findsOneWidget);
  });

  testWidgets(
    'page: first row stays visible, map keeps height at 1.3 text scale',
    (t) async {
      t.view.physicalSize = const Size(360, 640);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          theme: buildTheme(Brightness.light),
          builder: (c, w) => MediaQuery(
            data: MediaQuery.of(c)
                .copyWith(textScaler: const TextScaler.linear(1.3)),
            child: w!,
          ),
          home: MapTestPage(
            probes: {MapProviderKind.mapbox: () => FakeProbe()},
          ),
        ),
      );
      final mapH = t.getSize(find.byKey(const Key('fake-map'))).height;
      expect(mapH, greaterThan(150));
      await t.drag(
        find.text('Tap a country to change its status'),
        const Offset(0, -400),
      );
      await t.pump();
      expect(
        t.getTopLeft(find.text('Globe')).dy,
        greaterThan(t.getBottomLeft(find.byKey(const Key('fake-map'))).dy),
      );
      expect(t.getSize(find.byKey(const Key('fake-map'))).height, mapH);
      expect(t.takeException(), isNull);
    },
  );
}
