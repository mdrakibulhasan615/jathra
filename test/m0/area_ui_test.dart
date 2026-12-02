import 'dart:async';

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/design/design.dart';
import 'package:summit_tracker/m0/area_view_controller.dart';
import 'package:summit_tracker/m0/hatch_tile.dart';
import 'package:summit_tracker/m0/m0_probes.dart';
import 'package:summit_tracker/m0/map_probe.dart';
import 'package:summit_tracker/m0/map_test_page.dart';
import 'package:summit_tracker/m0/status_colors.dart';

class _Probe extends MapProbe {
  @override
  void setProjection(bool globe) {}
  @override
  void setStatuses(Map<String, Status> statuses) {}
  @override
  void focus(double lon, double lat, double zoom) {}
  @override
  Stream<String> get onCountryTap => const Stream.empty();
  @override
  ValueListenable<String?> get error => ValueNotifier<String?>(null);
  @override
  Widget build(BuildContext context) =>
      const SizedBox.expand(key: Key('fake-map'));
  @override
  void dispose() {}
}

class _Areas implements AreaViewController {
  final taps = StreamController<AreaTap>.broadcast();
  final stats = ValueNotifier<AreaLoadStats?>(null);
  final calls = <String?>[];

  @override
  void showAreas(String? iso3) => calls.add(iso3);
  @override
  void setAreaStatus(String id, Status status) {}
  @override
  Stream<AreaTap> get onAreaTap => taps.stream;
  @override
  ValueListenable<AreaLoadStats?> get loadStats => stats;
}

Future<_Areas> _pump(WidgetTester t) async {
  t.view.physicalSize = const Size(360, 640);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final a = _Areas();
  await t.pumpWidget(
    MaterialApp(
      theme: buildTheme(Brightness.light),
      builder: (c, w) => MediaQuery(
        data: MediaQuery.of(c)
            .copyWith(textScaler: const TextScaler.linear(1.3)),
        child: w!,
      ),
      home: MapTestPage(
        areas: a,
        probes: {
          MapProviderKind.mapbox: _Probe.new,
          MapProviderKind.maplibre: _Probe.new,
        },
      ),
    ),
  );
  return a;
}

void main() {
  testWidgets('Areas switch: MapLibre only', (t) async {
    await _pump(t);
    expect(find.text('Areas: MapLibre only'), findsOneWidget);
    expect(find.text('Areas'), findsNothing);
    await t.ensureVisible(find.text('MapLibre'));
    await t.tap(find.text('MapLibre'));
    await t.pump();
    expect(find.text('Areas: MapLibre only'), findsNothing);
    expect(find.text('Country'), findsOneWidget);
    expect(find.text('Areas'), findsOneWidget);
    expect(find.text('Malaysia'), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('chooser, approximate chip, stats', (t) async {
    final a = await _pump(t);
    await t.ensureVisible(find.text('MapLibre'));
    await t.tap(find.text('MapLibre'));
    await t.pump();
    await t.tap(find.text('Areas'));
    await t.pump();
    expect(a.calls, ['MYS']);
    await t.ensureVisible(find.text('Brunei'));
    await t.tap(find.text('Brunei'));
    await t.pump();
    expect(a.calls.last, 'BRN');
    await t.ensureVisible(find.text('Malaysia'));
    await t.tap(find.text('Malaysia'));
    await t.pump();
    expect(a.calls.last, 'MYS');

    a.stats.value = const AreaLoadStats(
      loadMs: 120,
      geoJsonMs: 30,
      addMs: 45,
      count: 13,
    );
    a.taps.add(const AreaTap('a1', 'Kuching', false));
    await t.pump();
    expect(find.text('Last tap: Kuching: Been'), findsOneWidget);
    expect(find.text('Approximate shape'), findsNothing);
    a.taps.add(const AreaTap('a2', 'Tutong', true));
    await t.pump();
    expect(find.text('Last tap: Tutong: Been'), findsOneWidget);
    expect(find.text('Approximate shape'), findsOneWidget);
    expect(find.textContaining('120 ms'), findsOneWidget);
    expect(find.textContaining('13 shapes'), findsOneWidget);

    await t.ensureVisible(find.byTooltip('Data credits'));
    await t.tap(find.byTooltip('Data credits'));
    await t.pumpAndSettle();
    expect(find.textContaining('geoBoundaries'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('hatch tile builds, 32 px', (t) async {
    await t.runAsync(() async {
      for (final b in Brightness.values) {
        final img = await buildHatchTile(b);
        expect([img.width, img.height], [32, 32]);
      }
    });
  });

  testWidgets('long stats do not push the Areas controls out of sight', (
    t,
  ) async {
    final a = await _pump(t);
    await t.ensureVisible(find.text('MapLibre'));
    await t.tap(find.text('MapLibre'));
    await t.pump();
    await t.tap(find.text('Areas'));
    await t.pump();
    a.stats.value = const AreaLoadStats(
      loadMs: 1234,
      geoJsonMs: 567,
      addMs: 890,
      count: 1313,
    );
    a.taps.add(const AreaTap('a2', 'Tutong Kampong Long Name', true));
    await t.pump();
    final map = t.getBottomLeft(find.byKey(const Key('fake-map'))).dy;
    for (final l in ['Country', 'Areas', 'Malaysia', 'Brunei']) {
      final r = t.getRect(find.text(l));
      expect(r.top, greaterThan(map), reason: l);
      expect(r.bottom, lessThan(640), reason: l);
    }
    expect(t.takeException(), isNull);
  });
}
