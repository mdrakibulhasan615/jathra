// T-027 off-device screenshots: map legend filter chips and the share page chip row.
// Frosted fallback: flutter test has no shader filters.
// Run: flutter test test/app/t027_shots_test.dart --dart-define=SHOTS=true
// Output: .shots/t27_*.png
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/app/map/map_session.dart' show MapLook;
import 'package:summit_tracker/app/map/map_tab_view.dart';
import 'package:summit_tracker/app/map/status_colors.dart' show Status, filterMarks;
import 'package:summit_tracker/app/share/share_card.dart';
import 'package:summit_tracker/app/share/share_page.dart';
import 'package:summit_tracker/app/shell.dart';
import 'package:summit_tracker/data/place_status.dart';
import 'package:summit_tracker/data/world_shapes.dart';
import 'package:summit_tracker/design/design.dart';

import 'helpers.dart' show loadAppFont, sampleText;

const _shots = bool.fromEnvironment('SHOTS');
final _key = GlobalKey();

/// Dark map stand-in with three marked "countries".
class _FakeMap extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    c.drawRect(Offset.zero & s, Paint()..color = Palette.mapWater);
    final land = Paint()..color = Palette.mapLand;
    for (var i = 0; i < 14; i++) {
      final x = (i * 97 % 360).toDouble(), y = (i * 173 % 900).toDouble();
      c.drawRRect(RRect.fromLTRBR(x, y, x + 140, y + 110, const Radius.circular(30)), land);
    }
  }

  @override
  bool shouldRepaint(_FakeMap old) => false;
}

Int32List _box(int x0, int y0, int x1, int y1) => Int32List.fromList([x0, y0, x1, y0, x1, y1, x0, y1]);

final WorldShapes _shapes = {
  'AAA': [_box(-1200, 500, -700, 200)],
  'BBB': [_box(-200, 600, 300, 300)],
  'CCC': [_box(600, 400, 1200, 0)],
};
const _marks = {'AAA': PlaceStatus.been, 'BBB': PlaceStatus.lived, 'CCC': PlaceStatus.wishlist};

Future<void> _shot(WidgetTester t, String name, Widget home, {double scale = 1}) async {
  t.view.devicePixelRatio = 2.6;
  t.view.physicalSize = const Size(1071.2, 2379);
  addTearDown(t.view.reset);
  await t.pumpWidget(RepaintBoundary(
    key: _key,
    child: MaterialApp(
      theme: buildTheme(),
      debugShowCheckedModeBanner: false,
      builder: (c, w) => MediaQuery(
        data: MediaQuery.of(c).copyWith(
          textScaler: TextScaler.linear(scale),
          padding: const EdgeInsets.only(top: 40, bottom: 24),
        ),
        child: w!,
      ),
      home: home,
    ),
  ));
  await t.pumpAndSettle();
  expect(t.takeException(), isNull);
  final b = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await b.toImage(pixelRatio: t.view.devicePixelRatio);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('.shots/t27_$name.png')
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  });
}

Widget _map(Set<Status> shown) => Shell(
  initialIndex: 0,
  mapTab: MapTabView(
    mapSlot: CustomPaint(painter: _FakeMap()),
    look: ValueNotifier(MapLook.flat),
    shown: ValueNotifier(shown),
    onToggle: (_) {},
    onMapChoice: () {},
    onSearch: () {},
    onZoomIn: () {},
    onZoomOut: () {},
    note: ValueNotifier<String?>('Map data is still loading.'),
  ),
  mountainsTab: const SizedBox(),
  statsTab: const SizedBox(),
  settingsTab: const SizedBox(),
);

Widget _share(Set<Status> shown) => ShareView(
  captureKey: GlobalKey(),
  shown: shown,
  onToggle: (_) {},
  onShare: () {},
  card: ShareCard(shapes: _shapes, statuses: filterMarks(_marks, shown), shown: shown, text: sampleText),
);

const _all = {Status.been, Status.lived, Status.wishlist};

void main() {
  setUpAll(loadAppFont);
  testWidgets('shots: legend all shown', (t) => _shot(t, 'map_all', _map(_all)), skip: !_shots);
  testWidgets('shots: legend Been hidden', (t) => _shot(t, 'map_been_hidden', _map({Status.lived, Status.wishlist})), skip: !_shots);
  testWidgets('shots: legend all hidden', (t) => _shot(t, 'map_none', _map({})), skip: !_shots);
  testWidgets('shots: legend Been hidden 200%', (t) => _shot(t, 'map_200', _map({Status.lived, Status.wishlist}), scale: 2), skip: !_shots);
  testWidgets('shots: share default', (t) => _shot(t, 'share_default', _share(ShareView.defaultShown)), skip: !_shots);
  testWidgets('shots: share Wishlist on', (t) => _shot(t, 'share_all', _share(_all)), skip: !_shots);
  testWidgets('shots: share Lived hidden, lived as Been (T-029)', (t) => _shot(t, 'share_lived_hidden', _share({Status.been})), skip: !_shots);
  testWidgets('shots: share 200%', (t) => _shot(t, 'share_200', _share(ShareView.defaultShown), scale: 2), skip: !_shots);
}
