// T-036 view tests: MountainPageView order and buttons, Log a climb sheet (year required, notes counter, offer step).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/app/mountains/climb_sheet.dart';
import 'package:summit_tracker/app/mountains/mountain_page_view.dart';
import 'package:summit_tracker/data/db/app_db.dart' show Climb, Peak;
import 'package:summit_tracker/design/design.dart';

import 'helpers.dart';

Climb _c(String id, int y, int? m, int? d, {String? route, String? partners, String? notes}) => Climb(
    id: id, peakId: 'peak:Q1', year: y, month: m, day: d, route: route, partners: partners, notes: notes,
    createdAt: DateTime.utc(2026), updatedAt: DateTime.utc(2026), dirty: false);

const _peak = Peak(id: 'peak:Q1', name: 'Mount Kinabalu', height: 4095, lat: 0, lon: 0, range: 'Crocker Range');

MountainPageData _data({List<Climb> climbs = const [], bool wish = false, List<(String, String)> offer = const []}) =>
    MountainPageData(
      peak: _peak,
      countries: const [(id: 'MYS', name: 'Malaysia', rank: 1)],
      jathraRank: 412,
      jathraTotal: 3412,
      challenges: const ['hp'],
      climbs: climbs,
      wishlisted: wish,
      offer: offer,
    );

final _climbs = [
  _c('a', 2026, 3, 14, route: 'Timpohon Trail', partners: 'Aina', notes: 'Clear sky at the top.'),
  _c('b', 2019, 3, null, route: 'Mesilau Trail'),
  _c('c', 2015, null, null),
];

class _Calls {
  int wish = 0;
  final saved = <(ClimbInput, Climb?)>[];
  final marked = <String>[];
}

Future<_Calls> _pump(WidgetTester t, MountainPageData d, {double h = 2000}) async {
  t.view.physicalSize = Size(400, h);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final calls = _Calls();
  await t.pumpWidget(MaterialApp(
    theme: buildTheme(),
    home: MountainPageView(
      data: d,
      onToggleWishlist: () => calls.wish++,
      onSaveClimb: (v, e) async => calls.saved.add((v, e)),
      onDeleteClimb: (_) async {},
      onMarkBeen: (id) async => calls.marked.add(id),
      onReportError: () {},
    ),
  ));
  await t.pumpAndSettle();
  return calls;
}

double _y(WidgetTester t, Finder f) => t.getTopLeft(f.first).dy;

void main() {
  setUpAll(loadAppFont);

  testWidgets('order: name, region, height, ranks, challenges, climbs (given order), report link', (t) async {
    await _pump(t, _data(climbs: _climbs));
    final order = [
      find.text('Mount Kinabalu'),
      find.textContaining('Crocker Range'),
      find.bySemanticsLabel('Height 4,095 metres'),
      find.bySemanticsLabel(RegExp('Rank 1 in Malaysia')),
      find.text('PART OF'),
      find.textContaining('YOUR CLIMBS'),
      find.textContaining('14 March 2026'),
      find.textContaining('March 2019'),
      find.text('2015'),
      find.text('Report an error'),
    ];
    for (final f in order) {
      expect(f, findsWidgets, reason: '$f');
    }
    for (var i = 1; i < order.length; i++) {
      expect(_y(t, order[i - 1]) < _y(t, order[i]), isTrue, reason: '${order[i - 1]} above ${order[i]}');
    }
    expect(find.text('4,095 m'), findsOneWidget, reason: 'height in whole metres');
    expect(find.textContaining('YOUR CLIMBS · 3'), findsOneWidget);
    expect(find.text('Self-reported'), findsNWidgets(3));
    expect(find.text('Climbed'), findsNWidgets(3));
    expect(find.text('With Aina'), findsOneWidget);
    expect(find.text('Clear sky at the top.'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('not climbed: Wishlist toggle + Log a climb; no Log another climb', (t) async {
    final calls = await _pump(t, _data(), h: 800);
    expect(find.text('No climbs logged here yet.'), findsOneWidget);
    expect(find.text('Log a climb'), findsOneWidget);
    expect(find.text('Log another climb'), findsNothing);
    final wish = find.bySemanticsLabel(RegExp('Wishlist'));
    expect(wish, findsOneWidget);
    await t.tap(wish);
    await t.pump();
    expect(calls.wish, 1);
  });

  testWidgets('climbed: only a full-width Log another climb, Wishlist hidden', (t) async {
    await _pump(t, _data(climbs: [_climbs.first], wish: true), h: 800);
    expect(find.text('Log another climb'), findsOneWidget);
    expect(find.text('Log a climb'), findsNothing);
    expect(find.bySemanticsLabel(RegExp('Wishlist')), findsNothing);
    final w = t.getSize(find.ancestor(of: find.text('Log another climb'), matching: find.byType(AppButton))).width;
    expect(w, greaterThan(300), reason: 'full width on a 400 dp screen');
  });

  testWidgets('sheet: Save without year shows the year error and does not save', (t) async {
    final calls = await _pump(t, _data(), h: 800);
    await t.tap(find.text('Log a climb'));
    await t.pumpAndSettle();
    expect(find.text('Year is required. Month and day are optional.'), findsOneWidget);
    await t.tap(find.text('Save climb'));
    await t.pumpAndSettle();
    expect(find.text('Pick the year of the climb.'), findsOneWidget);
    expect(calls.saved, isEmpty);
    expect(find.byType(ClimbSheet), findsOneWidget, reason: 'sheet stays open');
  });

  testWidgets('sheet: notes counter counts characters', (t) async {
    await _pump(t, _data(), h: 800);
    await t.tap(find.text('Log a climb'));
    await t.pumpAndSettle();
    expect(find.text('0 / 2,000'), findsOneWidget);
    final notes = find.byType(EditableText).last; // Notes is the last field
    await t.enterText(notes, 'Hello');
    await t.pump();
    expect(find.text('5 / 2,000'), findsOneWidget);
  });

  testWidgets('sheet: pick year, save -> onSave with values; no offer closes the sheet', (t) async {
    final calls = await _pump(t, _data(), h: 800);
    await t.tap(find.text('Log a climb'));
    await t.pumpAndSettle();
    await t.tap(find.text('Year').first);
    await t.pumpAndSettle();
    await t.tap(find.text('2025').last);
    await t.pumpAndSettle();
    await t.tap(find.text('Save climb'));
    await t.pumpAndSettle();
    expect(calls.saved, hasLength(1));
    final (v, editing) = calls.saved.single;
    expect([v.year, v.month, v.day, v.route, v.partners, v.notes], [2025, null, null, null, null, null]);
    expect(editing, isNull);
    expect(find.byType(ClimbSheet), findsNothing);
    expect(calls.marked, isEmpty, reason: 'never auto-marks');
  });

  testWidgets('sheet: one offer country -> "Mark Malaysia as Been?" in the same sheet', (t) async {
    final calls = await _pump(t, _data(offer: const [('MYS', 'Malaysia')]), h: 800);
    await t.tap(find.text('Log a climb'));
    await t.pumpAndSettle();
    await t.tap(find.text('Year').first);
    await t.pumpAndSettle();
    await t.tap(find.text('2025').last);
    await t.pumpAndSettle();
    await t.tap(find.text('Save climb'));
    await t.pumpAndSettle();
    expect(find.text('Mark Malaysia as Been?'), findsOneWidget);
    expect(calls.marked, isEmpty, reason: 'never auto-marks');
    await t.tap(find.text('Mark Malaysia as Been'));
    await t.pumpAndSettle();
    expect(calls.marked, ['MYS']);
    expect(find.byType(ClimbSheet), findsNothing);
  });

  testWidgets('sheet: border peak offer asks which country', (t) async {
    await _pump(t, _data(offer: const [('IND', 'India'), ('NPL', 'Nepal')]), h: 800);
    await t.tap(find.text('Log a climb'));
    await t.pumpAndSettle();
    await t.tap(find.text('Year').first);
    await t.pumpAndSettle();
    await t.tap(find.text('2025').last);
    await t.pumpAndSettle();
    await t.tap(find.text('Save climb'));
    await t.pumpAndSettle();
    expect(find.text('Mark a country as Been?'), findsOneWidget);
    expect(find.bySemanticsLabel('Mark India as Been'), findsOneWidget);
    expect(find.bySemanticsLabel('Mark Nepal as Been'), findsOneWidget);
  });

  testWidgets('edit: menu Edit opens prefilled sheet, save passes the climb, never offers', (t) async {
    final calls = await _pump(t, _data(climbs: [_climbs.first], offer: const [('MYS', 'Malaysia')]), h: 1400);
    await t.tap(find.byIcon(Ph.dotsThree));
    await t.pumpAndSettle();
    await t.tap(find.text('Edit climb').last);
    await t.pumpAndSettle();
    expect(find.text('Save changes'), findsOneWidget);
    expect(find.text('Timpohon Trail'), findsOneWidget);
    await t.tap(find.text('Save changes'));
    await t.pumpAndSettle();
    expect(calls.saved.single.$2?.id, 'a');
    expect(calls.saved.single.$1.year, 2026);
    expect(find.text('Mark Malaysia as Been?'), findsNothing);
  });
}
