import 'dart:io';

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/services.dart' show ByteData, FontLoader;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/design/design.dart';
import 'package:summit_tracker/m0/route3d/route3d_controller.dart';
import 'package:summit_tracker/m0/route3d/route3d_page.dart';

class FakeRoute3d implements Route3dController {
  final err = ValueNotifier<String?>(null);
  final nt = ValueNotifier<String?>(null);
  final rp = ValueNotifier<bool>(false);
  final calls = <String>[];

  final rs = ValueNotifier<List<RouteInfo>>(const [
    RouteInfo(id: 'a', title: 'Kinabalu'),
    RouteInfo(id: 'b', title: 'Rinjani'),
  ]);
  final sel = ValueNotifier<String?>('a');
  final rd = ValueNotifier<bool>(true);
  var disposed = 0;
  @override
  ValueListenable<List<RouteInfo>> get routes => rs;
  @override
  ValueListenable<String?> get selectedRouteId => sel;
  @override
  ValueListenable<String?> get error => err;
  @override
  ValueListenable<String?> get note => nt;
  @override
  ValueListenable<bool> get replaying => rp;
  @override
  ValueListenable<bool> get ready => rd;
  @override
  void setTerrain(bool on) => calls.add('terrain:$on');
  @override
  void setExaggeration(double v) => calls.add('exag:$v');
  @override
  void setPitch(double d) => calls.add('pitch:$d');
  @override
  void selectRoute(String id) {
    calls.add('route:$id');
    sel.value = id;
  }

  @override
  void replay() {
    calls.add('replay');
    rp.value = true;
  }

  @override
  void stop() {
    calls.add('stop');
    rp.value = false;
  }

  @override
  Widget buildMap(BuildContext context) =>
      const SizedBox.expand(key: Key('fake-map'));
  @override
  void dispose() => disposed++;
}

void main() {
  // The test font is Ahem (every glyph is one em wide). Load Inter: real widths.
  setUpAll(() async {
    final f = FontLoader('Inter');
    for (final n in ['Regular', 'Medium', 'SemiBold']) {
      f.addFont(
        Future.value(ByteData.sublistView(File('fonts/Inter-$n.ttf').readAsBytesSync())),
      );
    }
    await f.load();
  });

  testWidgets('route3d page: controls call the controller', (t) async {
    t.view.physicalSize = const Size(360, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final fake = FakeRoute3d();
    await t.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        builder: (c, w) => MediaQuery(
          data: MediaQuery.of(c)
              .copyWith(textScaler: const TextScaler.linear(1.3)),
          child: w!,
        ),
        home: Route3dPage(controller: fake),
      ),
    );
    expect(find.byKey(const Key('fake-map')), findsOneWidget);
    // First rows stay reachable.
    expect(find.text('Replay'), findsOneWidget);
    expect(find.text('Kinabalu'), findsOneWidget);

    await t.tap(find.text('Rinjani'));
    expect(fake.calls.last, 'route:b');

    await t.ensureVisible(find.text('Replay'));
    await t.pump();
    await t.tap(find.text('Replay'));
    await t.pump();
    expect(fake.calls.last, 'replay');
    expect(find.text('Stop'), findsWidgets);
    expect(find.text('Replay'), findsNothing);
    await t.ensureVisible(find.text('Stop').first);
    await t.pump();
    await t.tap(find.text('Stop').first);
    await t.pump();
    expect(fake.calls.last, 'stop');
    expect(find.text('Replay'), findsOneWidget);

    // The stats block is pinned: both rows are on screen without a scroll.
    for (final name in ['Raster, 0 frames', 'UI thread, 0 frames']) {
      final r = t.getRect(find.textContaining(name));
      expect(r.bottom <= 640 && r.top >= 0, isTrue, reason: name);
    }
    expect(find.textContaining('>16.7 ms'), findsNWidgets(2));
    expect(find.byTooltip('Clear stats'), findsOneWidget);

    await t.ensureVisible(find.byType(Switch));
    await t.pump();
    await t.tap(find.byType(Switch));
    expect(fake.calls.last, 'terrain:false');
    await t.ensureVisible(find.byType(Slider).first);
    await t.pump();
    await t.drag(find.byType(Slider).first, const Offset(60, 0));
    expect(fake.calls.any((e) => e.startsWith('exag:')), isTrue);
    await t.ensureVisible(find.byType(Slider).last);
    await t.pump();
    await t.drag(find.byType(Slider).last, const Offset(-60, 0));
    expect(fake.calls.any((e) => e.startsWith('pitch:')), isTrue);
    expect(t.takeException(), isNull);
  });

  testWidgets('route3d page: banners show', (t) async {
    t.view.physicalSize = const Size(360, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final fake = FakeRoute3d();
    await t.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.dark),
        home: Route3dPage(controller: fake),
      ),
    );
    fake.err.value = 'Mapbox token is missing.';
    fake.nt.value = 'Terrain is off on this device.';
    await t.pump();
    expect(find.text('Mapbox token is missing.'), findsOneWidget);
    expect(find.text('Terrain is off on this device.'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('route3d page: chips follow the route list and selection', (
    t,
  ) async {
    t.view.physicalSize = const Size(360, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final fake = FakeRoute3d();
    fake.rs.value = const [];
    fake.sel.value = null;
    await t.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        home: Route3dPage(controller: fake),
      ),
    );
    expect(find.text('Loading routes'), findsOneWidget);
    expect(find.text('Kinabalu'), findsNothing);
    fake.rs.value = const [
      RouteInfo(id: 'a', title: 'Kinabalu'),
      RouteInfo(id: 'b', title: 'Rinjani'),
    ];
    fake.sel.value = 'a';
    await t.pump();
    expect(find.text('Loading routes'), findsNothing);
    expect(find.text('Rinjani'), findsOneWidget);
    bool selected(String label) => find
        .ancestor(of: find.text(label), matching: find.byType(Semantics))
        .evaluate()
        .map((e) => (e.widget as Semantics).properties.selected)
        .firstWhere((v) => v != null)!;
    expect(selected('Kinabalu'), isTrue);
    await t.tap(find.text('Rinjani'));
    await t.pump();
    expect(selected('Rinjani'), isTrue);
    expect(selected('Kinabalu'), isFalse);
  });

  testWidgets('route3d page: long note keeps the map above 45%, can close', (
    t,
  ) async {
    t.view.physicalSize = const Size(360, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final fake = FakeRoute3d();
    await t.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        builder: (c, w) => MediaQuery(
          data: MediaQuery.of(c)
              .copyWith(textScaler: const TextScaler.linear(1.3)),
          child: w!,
        ),
        home: Route3dPage(controller: fake),
      ),
    );
    final long =
        'Map tiles did not load (slow or offline): ${'ERR_CONNECTION_CLOSED ' * 12}';
    fake.nt.value = long;
    await t.pump();
    expect(find.text(long), findsOneWidget);
    expect(
      t.getSize(find.byKey(const Key('fake-map'))).height,
      greaterThanOrEqualTo(640 * .45),
    );
    await t.tap(find.byTooltip('Close'));
    await t.pump();
    expect(find.text(long), findsNothing);
    fake.nt.value = null;
    await t.pump();
    expect(t.takeException(), isNull);
  });

  testWidgets('route3d page: Replay is off until the map is ready', (t) async {
    t.view.physicalSize = const Size(360, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final fake = FakeRoute3d()..rd.value = false;
    await t.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        builder: (c, w) => MediaQuery(
          data: MediaQuery.of(c)
              .copyWith(textScaler: const TextScaler.linear(1.3)),
          child: w!,
        ),
        home: Route3dPage(controller: fake),
      ),
    );
    // No token: short label, reason as a caption, no overflow, Theme not clipped.
    expect(find.text('Replay'), findsOneWidget);
    expect(find.text('Map not ready'), findsOneWidget);
    await t.ensureVisible(find.textContaining('Theme'));
    expect(t.getRect(find.textContaining('Theme')).right <= 360, isTrue);
    expect(t.takeException(), isNull);
    await t.tap(find.textContaining('Replay'), warnIfMissed: false);
    expect(fake.calls.contains('replay'), isFalse);
    fake.rd.value = true;
    await t.pump();
    await t.ensureVisible(find.text('Replay'));
    await t.pump();
    await t.tap(find.text('Replay'));
    expect(fake.calls.last, 'replay');
  });

  testWidgets('demo: a theme change keeps the same controller', (t) async {
    var made = 0;
    late FakeRoute3d fake;
    Route3dController factory() {
      made++;
      return fake = FakeRoute3d();
    }

    final mode = ValueNotifier(Brightness.light);
    await t.pumpWidget(
      ValueListenableBuilder<Brightness>(
        valueListenable: mode,
        builder: (_, b, _) => MaterialApp(
          theme: buildTheme(b),
          home: Builder(
            builder: (ctx) => TextButton(
              onPressed: () {
                final c = factory();
                Navigator.push(
                  ctx,
                  MaterialPageRoute<void>(
                    builder: (_) => Route3dPage(controller: c),
                  ),
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    mode.value = Brightness.dark;
    await t.pumpAndSettle();
    expect(made, 1);
    expect(fake.disposed, 0);
    await t.pageBack();
    await t.pumpAndSettle();
    expect(fake.disposed, 1);
  });
}
