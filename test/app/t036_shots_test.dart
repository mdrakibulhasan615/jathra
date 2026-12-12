// T-036 off-device screenshots: mountain page (climbed, not climbed border peak) and the Log a climb sheet.
// Run: flutter test test/app/t036_shots_test.dart --dart-define=SHOTS=true
// Output: .shots/t36_*.png (360 dp wide at DPR 2.6).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/app/mountains/mountain_page_view.dart';
import 'package:summit_tracker/data/db/app_db.dart' show Climb, Peak;
import 'package:summit_tracker/design/design.dart';

import 'helpers.dart';

const _shots = bool.fromEnvironment('SHOTS');
final _key = GlobalKey();

Climb _c(String id, int y, int? m, int? d, {String? route, String? partners, String? notes}) => Climb(
      id: id, peakId: 'peak:Q1', year: y, month: m, day: d, route: route, partners: partners, notes: notes,
      createdAt: DateTime.utc(2026), updatedAt: DateTime.utc(2026), dirty: false);

final _kinabalu = MountainPageData(
  peak: const Peak(id: 'peak:Q1', name: 'Mount Kinabalu', height: 4095, lat: 0, lon: 0, range: 'Crocker Range'),
  countries: const [(id: 'MYS', name: 'Malaysia', rank: 1)],
  jathraRank: 412,
  jathraTotal: 3412,
  challenges: const ['hp', 'my10'],
  climbs: [
    _c('a', 2026, 3, 14, route: 'Timpohon Trail', partners: 'Aina and Daniel',
        notes: "Started 2 a.m. from Laban Rata. Clear sky at Low's Peak and sunrise over the Crocker Range. Cold wind on the last granite slabs."),
    _c('b', 2019, 3, null, route: 'Mesilau Trail', notes: 'First climb. Rain the whole way down from Sayat-Sayat.'),
  ],
);

const _kangch = MountainPageData(
  peak: Peak(id: 'peak:Q2', name: 'Kangchenjunga', height: 8586, lat: 0, lon: 0, range: 'Kangchenjunga Himal'),
  countries: [(id: 'IND', name: 'India', rank: 1), (id: 'NPL', name: 'Nepal', rank: 3)],
  jathraRank: 3,
  jathraTotal: 3412,
  challenges: ['8000', 'hp'],
  wishlisted: true,
  offer: [('IND', 'India'), ('NPL', 'Nepal')],
);

Future<void> _pump(WidgetTester t, MountainPageData d, {double h = 800}) async {
  t.view.devicePixelRatio = 2.6;
  t.view.physicalSize = Size(936, h * 2.6);
  addTearDown(t.view.reset);
  await t.pumpWidget(RepaintBoundary(
    key: _key,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      builder: (c, w) => MediaQuery(
        data: MediaQuery.of(c).copyWith(padding: const EdgeInsets.only(top: 40, bottom: 24)),
        child: w!,
      ),
      home: MountainPageView(
        data: d,
        onToggleWishlist: () {},
        onSaveClimb: (_, _) async {},
        onDeleteClimb: (_) async {},
        onMarkBeen: (_) async {},
        onReportError: () {},
      ),
    ),
  ));
  await t.pumpAndSettle();
}

Future<void> _save(WidgetTester t, String name) async {
  expect(t.takeException(), isNull);
  final b = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await b.toImage(pixelRatio: t.view.devicePixelRatio);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('.shots/t36_$name.png')
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  });
}

void main() {
  setUpAll(loadAppFont);
  final skip = !_shots;

  testWidgets('shots: climbed page (tall)', (t) async {
    await _pump(t, _kinabalu, h: 1500);
    await _save(t, 'climbed');
  }, skip: skip);

  testWidgets('shots: border peak, wishlisted', (t) async {
    await _pump(t, _kangch);
    await _save(t, 'border');
  }, skip: skip);

  testWidgets('shots: log sheet with year error', (t) async {
    await _pump(t, _kangch);
    await t.tap(find.text('Log a climb'));
    await t.pumpAndSettle();
    await t.tap(find.text('Save climb'));
    await t.pumpAndSettle();
    await _save(t, 'sheet');
  }, skip: skip);
}
