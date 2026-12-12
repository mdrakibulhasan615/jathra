// T-024 off-device screenshots: the Map style sheet states and the green attribution strip.
// Frosted fallback: flutter test has no shader filters.
// Run: flutter test test/app/t024_shots_test.dart --dart-define=SHOTS=true
// Output: .shots/t24_*.png
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/app/map/map_session.dart' show MapLook;
import 'package:summit_tracker/app/map/map_style_sheet.dart';
import 'package:summit_tracker/app/map/map_tab_view.dart';
import 'package:summit_tracker/app/shell.dart';
import 'package:summit_tracker/design/design.dart';

import 'helpers.dart' show loadAppFont;

const _shots = bool.fromEnvironment('SHOTS');
final _key = GlobalKey();
final _home = GlobalKey();

/// Green map stand-in: blue-grey water and moss land with three marks.
class _FakeGreenMap extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    c.drawRect(Offset.zero & s, Paint()..color = const Color(0xFF1A232D));
    final land = Paint()..color = const Color(0xFF3E5A2E);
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
  bool shouldRepaint(_FakeGreenMap old) => false;
}

/// [prep] null: the map tab only (green look, attribution strip). Else the sheet shows over it.
Future<void> _shot(WidgetTester t, String name, {GreenPrep? prep, MapLook look = MapLook.flat, double scale = 1}) async {
  t.view.devicePixelRatio = 2.6;
  t.view.physicalSize = const Size(1071.2, 2379);
  addTearDown(t.view.reset);
  await t.pumpWidget(RepaintBoundary(
    key: _key,
    child: MaterialApp(
      theme: buildTheme(),
      debugShowCheckedModeBanner: false,
      // Above the Navigator: the pushed sheet route gets the text scale too.
      builder: (c, w) => MediaQuery(
        data: MediaQuery.of(c).copyWith(
          textScaler: TextScaler.linear(scale),
          padding: const EdgeInsets.only(top: 40, bottom: 24),
        ),
        child: w!,
      ),
      home: Shell(
        key: _home,
        mapTab: MapTabView(
          mapSlot: CustomPaint(painter: _FakeGreenMap()),
          look: ValueNotifier(look),
          onMapChoice: () {},
          onSearch: () {},
          onZoomIn: () {},
          onZoomOut: () {},
        ),
        mountainsTab: const SizedBox(),
        statsTab: const SizedBox(),
        settingsTab: const SizedBox(),
      ),
    ),
  ));
  await t.pumpAndSettle();
  if (prep != null) {
    unawaited(showMapStyleSheet(
      _home.currentContext!,
      look: ValueNotifier(look),
      prep: ValueNotifier(prep),
      onSelect: (_) async => false,
    ));
    // The preparing spinner never settles: pump past the 300 ms slide instead.
    for (var i = 0; i < 5; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
  }
  expect(t.takeException(), isNull);
  final b = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await b.toImage(pixelRatio: t.view.devicePixelRatio);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('.shots/t24_$name.png')
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  });
}

void main() {
  setUpAll(loadAppFont);
  testWidgets('shots: sheet idle', (t) => _shot(t, 'sheet_idle', prep: GreenPrep.idle), skip: !_shots);
  testWidgets('shots: sheet preparing', (t) => _shot(t, 'sheet_preparing', prep: GreenPrep.preparing), skip: !_shots);
  testWidgets('shots: sheet failed', (t) => _shot(t, 'sheet_failed', prep: GreenPrep.failed), skip: !_shots);
  testWidgets('shots: sheet failed 200%', (t) => _shot(t, 'sheet_failed_200', prep: GreenPrep.failed, scale: 2), skip: !_shots);
  testWidgets('shots: sheet idle 200%, green selected', (t) => _shot(t, 'sheet_200', prep: GreenPrep.idle, look: MapLook.green, scale: 2), skip: !_shots);
  testWidgets('shots: green map tab, attribution strip', (t) => _shot(t, 'green_map', look: MapLook.green), skip: !_shots);
}
