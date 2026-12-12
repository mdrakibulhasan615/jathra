// T-028 off-device screenshots: Settings "Add countries in bulk" row and the pushed quick pick page (repeat mode).
// Run: flutter test test/app/t028_shots_test.dart --dart-define=SHOTS=true
// Output: .shots/t28_*.png (360 x 800 dp at DPR 2.6).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/app/quick_pick/quick_pick_page.dart';
import 'package:summit_tracker/app/settings/settings_tab_view.dart';
import 'package:summit_tracker/app/shell.dart';
import 'package:summit_tracker/app/stats/stats_tab_view.dart';
import 'package:summit_tracker/design/design.dart';

import 'helpers.dart';

const _shots = bool.fromEnvironment('SHOTS');
final _key = GlobalKey();

Widget _settings() => Shell(
  initialIndex: 3,
  mapTab: const ColoredBox(color: Color(0xFF1B2733)),
  mountainsTab: const SizedBox(),
  statsTab: StatsTabView(countries: '12 of 197', percent: '6.1%', continents: '3 of 6', includeTerritories: false, onShare: () {}),
  settingsTab: SettingsTabView(includeTerritories: true, onIncludeTerritories: (_) {}, onBulkAdd: () {}, onCredits: () {}, onDeleteAll: () {}),
);

// Same view the repeat route shows (quick_pick_screen.dart: skipLabel 'Cancel' when saveFlag is false).
Widget _repeatView() => QuickPickView(
  sections: sampleSections,
  existing: sampleExisting,
  picked: const {'EGY'},
  onToggle: (_) {},
  onSkip: () {},
  onDone: () {},
  skipLabel: 'Cancel',
);

Future<void> _shot(WidgetTester t, String name, {double scale = 1, bool push = false}) async {
  t.view.devicePixelRatio = 2.6;
  t.view.physicalSize = const Size(1071.2, 2379);
  addTearDown(t.view.reset);
  final home = _settings();
  await t.pumpWidget(RepaintBoundary(
    key: _key,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      builder: (c, w) => MediaQuery(
        data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale), padding: const EdgeInsets.only(top: 40, bottom: 24)),
        child: w!,
      ),
      home: home,
    ),
  ));
  await t.pumpAndSettle();
  expect(find.text('Add countries in bulk'), findsOneWidget);
  if (push) {
    Navigator.of(t.element(find.byWidget(home))).push(MaterialPageRoute<void>(builder: (_) => _repeatView()));
    await t.pumpAndSettle();
    expect(find.text('Cancel'), findsOneWidget);
  }
  expect(t.takeException(), isNull);
  final b = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await b.toImage(pixelRatio: t.view.devicePixelRatio);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('.shots/t28_$name.png')
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  });
}

void main() {
  setUpAll(loadAppFont);
  final skip = !_shots;

  testWidgets('shots: settings bulk row', (t) => _shot(t, 'settings'), skip: skip);
  testWidgets('shots: settings bulk row 200%', (t) => _shot(t, 'settings_200', scale: 2), skip: skip);
  testWidgets('shots: quick pick repeat', (t) => _shot(t, 'quick_pick_repeat', push: true), skip: skip);
  testWidgets('shots: quick pick repeat 200%', (t) => _shot(t, 'quick_pick_repeat_200', scale: 2, push: true), skip: skip);
}
