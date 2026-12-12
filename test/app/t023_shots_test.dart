// T-023 off-device screenshots (frosted fallback: flutter test has no shader filters).
// Run: flutter test test/app/t023_shots_test.dart --dart-define=SHOTS=true
// Output: .shots/t23_*.png
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/app/map/map_session.dart' show MapLook;
import 'package:summit_tracker/app/map/map_tab_view.dart';
import 'package:summit_tracker/app/shell.dart';
import 'package:summit_tracker/design/design.dart';

import 'helpers.dart' show loadAppFont;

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
    final marks = [Palette.been, Palette.lived, Palette.wishlist];
    for (var i = 0; i < 3; i++) {
      c.drawCircle(Offset(80.0 + i * 100, 220.0 + i * 120), 40, Paint()..color = marks[i].withValues(alpha: MapFill.tintLow));
    }
  }

  @override
  bool shouldRepaint(_FakeMap old) => false;
}

Future<void> _shot(WidgetTester t, String name, {int tab = 0, double scale = 1}) async {
  t.view.devicePixelRatio = 2.6;
  t.view.physicalSize = const Size(1071.2, 2379);
  addTearDown(t.view.reset);
  await t.pumpWidget(RepaintBoundary(
    key: _key,
    child: MaterialApp(
      theme: buildTheme(),
      home: Builder(
        builder: (c) => MediaQuery(
          data: MediaQuery.of(c).copyWith(
            textScaler: TextScaler.linear(scale),
            padding: const EdgeInsets.only(top: 40, bottom: 24),
          ),
          child: Shell(
            initialIndex: tab,
            mapTab: MapTabView(
              mapSlot: CustomPaint(painter: _FakeMap()),
              look: ValueNotifier(MapLook.flat),
              onMapChoice: () {},
              onSearch: () {},
              onZoomIn: () {},
              onZoomOut: () {},
              note: ValueNotifier<String?>('Map data is still loading.'),
            ),
            mountainsTab: const SizedBox(),
            statsTab: AppScaffold(
              title: 'Stats',
              background: Colors.transparent,
              body: GlassCard(
                child: const NumeralBlock(label: 'Countries visited', head: '12', tail: ' of 197', caption: '6.1% of the world'),
              ),
            ),
            settingsTab: const SizedBox(),
          ),
        ),
      ),
    ),
  ));
  await t.pumpAndSettle();
  expect(t.takeException(), isNull);
  final b = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await b.toImage(pixelRatio: t.view.devicePixelRatio);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('.shots/t23_$name.png')
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  });
}

void main() {
  setUpAll(loadAppFont);
  testWidgets('shots: map tab', (t) => _shot(t, 'map'), skip: !_shots);
  testWidgets('shots: map tab 200%', (t) => _shot(t, 'map_200', scale: 2), skip: !_shots);
  testWidgets('shots: stats over dimmed map', (t) => _shot(t, 'stats', tab: 2), skip: !_shots);
}
