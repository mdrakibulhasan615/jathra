// T-035 off-device screenshots: Mountains tab (peaks, challenges) and the 4-item pill.
// Run: flutter test test/app/t035_shots_test.dart --dart-define=SHOTS=true
// Output: .shots/t35_*.png (360 x 800 dp at DPR 2.6).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/app/mountains/mountains_tab_view.dart';
import 'package:summit_tracker/app/shell.dart';
import 'package:summit_tracker/data/db/app_db.dart' show Peak;
import 'package:summit_tracker/data/peaks_repository.dart';
import 'package:summit_tracker/design/design.dart';

import 'helpers.dart';

const _shots = bool.fromEnvironment('SHOTS');
final _key = GlobalKey();

Peak _p(String q, String name, int h, String? range) => Peak(id: 'peak:$q', name: name, height: h, lat: 0, lon: 0, range: range);
final _peaks = [
  _p('Q513', 'Mount Everest', 8849, 'Mahalangur Himal'),
  _p('Q43512', 'K2', 8611, 'Karakoram'),
  _p('Q137', 'Kangchenjunga', 8586, 'Kangchenjunga Himal'),
  _p('Q169', 'Lhotse', 8516, 'Mahalangur Himal'),
  _p('Q170', 'Makalu', 8485, 'Mahalangur Himal'),
  _p('Q171', 'Cho Oyu', 8188, 'Mahalangur Himal'),
  _p('Q172', 'Dhaulagiri I', 8167, 'Dhaulagiri Himal'),
  _p('Q173', 'Manaslu', 8163, 'Mansiri Himal'),
  _p('Q174', 'Nanga Parbat', 8126, 'Nanga Parbat Massif'),
  _p('Q175', 'Annapurna I', 8091, 'Annapurna Himal'),
  _p('Q176', 'Gasherbrum I', 8080, 'Karakoram'),
  _p('Q177', 'Broad Peak', 8051, 'Karakoram'),
];
const _countries = {
  'peak:Q513': ['CHN', 'NPL'], 'peak:Q43512': ['PAK', 'CHN'], 'peak:Q137': ['NPL', 'IND'], 'peak:Q169': ['NPL', 'CHN'],
  'peak:Q170': ['NPL', 'CHN'], 'peak:Q171': ['NPL', 'CHN'], 'peak:Q172': ['NPL'], 'peak:Q173': ['NPL'], 'peak:Q174': ['PAK'],
  'peak:Q175': ['NPL'], 'peak:Q176': ['PAK', 'CHN'], 'peak:Q177': ['PAK', 'CHN'],
};
const _names = {'CHN': 'China', 'NPL': 'Nepal', 'PAK': 'Pakistan', 'IND': 'India'};

List<ChallengeItem> _challenges() => [
  for (final (id, done, total) in const [('seven', 1, 7), ('8000', 2, 14), ('hp', 3, 197), ('my10', 10, 10)])
    ChallengeItem(
      id: id,
      title: challengeText[id]!.$1,
      blurb: challengeText[id]!.$2,
      done: done,
      total: total,
      complete: done == total,
      entries: [for (final p in _peaks.take(5)) (peakId: p.id, name: p.name, sub: '${fmtInt(p.height)} m', climbed: p.id == 'peak:Q513')],
    ),
];

Widget _view({Set<String> climbed = const {'peak:Q513', 'peak:Q170'}}) => MountainsTabView(
  loadScope: (_) async => [for (var i = 0; i < 3324; i++) RankedPeak(_peaks[i % _peaks.length], i + 1)],
  countriesOf: _countries,
  countryNames: _names,
  climbed: climbed,
  challenges: _challenges(),
  onOpenPeak: (_) {},
);

Future<void> _pump(WidgetTester t, {double scale = 1}) async {
  t.view.devicePixelRatio = 2.6;
  t.view.physicalSize = const Size(936, 2080); // 360 x 800 dp
  addTearDown(t.view.reset);
  await t.pumpWidget(RepaintBoundary(
    key: _key,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      builder: (c, w) => MediaQuery(
        data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale), padding: const EdgeInsets.only(top: 40, bottom: 24)),
        child: w!,
      ),
      home: Shell(
        initialIndex: 1,
        mapTab: const ColoredBox(color: Color(0xFF1B2733)),
        mountainsTab: _view(),
        statsTab: const SizedBox(),
        settingsTab: const SizedBox(),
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
    File('.shots/t35_$name.png')
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  });
}

void main() {
  setUpAll(loadAppFont);
  final skip = !_shots;

  testWidgets('shots: peaks', (t) async {
    await _pump(t);
    expect(find.textContaining('Rank of 3,324 peaks in Jathra'), findsOneWidget);
    await _save(t, 'peaks');
  }, skip: skip);

  testWidgets('shots: peaks 130%', (t) async {
    await _pump(t, scale: 1.3);
    await _save(t, 'peaks_130');
  }, skip: skip);

  testWidgets('shots: challenges', (t) async {
    await _pump(t);
    await t.tap(find.text('Challenges · 4'));
    await t.pumpAndSettle();
    await _save(t, 'challenges');
  }, skip: skip);

  testWidgets('empty search shows the request row', (t) async {
    await _pump(t);
    await t.enterText(find.byType(TextField), 'zzz');
    await t.pumpAndSettle();
    expect(find.text('Request this peak'), findsOneWidget);
    expect(find.text('Coming soon'), findsNothing);
    expect(t.takeException(), isNull);
  });
}
