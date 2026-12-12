// T-036 (tester): climb menu Delete -> confirm dialog; warns when the climb has photos; Cancel never deletes.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/app/mountains/mountain_page_view.dart';
import 'package:summit_tracker/data/db/app_db.dart' show Climb, Peak;
import 'package:summit_tracker/design/design.dart';

import 'helpers.dart';

final _climb = Climb(
    id: 'a', peakId: 'peak:Q1', year: 2026, month: 3, day: null, route: null, partners: null, notes: null,
    createdAt: DateTime.utc(2026), updatedAt: DateTime.utc(2026), dirty: false);

Future<List<Climb>> _pump(WidgetTester t, Map<String, int> photos) async {
  t.view.physicalSize = const Size(400, 1400);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final deleted = <Climb>[];
  await t.pumpWidget(MaterialApp(
    theme: buildTheme(),
    home: MountainPageView(
      data: MountainPageData(
        peak: const Peak(id: 'peak:Q1', name: 'Mount Kinabalu', height: 4095, lat: 0, lon: 0),
        countries: const [(id: 'MYS', name: 'Malaysia', rank: 1)],
        jathraRank: 1,
        jathraTotal: 10,
        challenges: const [],
        climbs: [_climb],
        wishlisted: false,
        offer: const [],
        photoCounts: photos,
      ),
      onToggleWishlist: () {},
      onSaveClimb: (_, _) async {},
      onDeleteClimb: (c) async => deleted.add(c),
    ),
  ));
  await t.pumpAndSettle();
  return deleted;
}

Future<void> _openDelete(WidgetTester t) async {
  await t.tap(find.byIcon(Ph.dotsThree));
  await t.pumpAndSettle();
  await t.tap(find.text('Delete climb').last);
  await t.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFont);

  testWidgets('no photos: plain warning; Cancel keeps the climb', (t) async {
    final deleted = await _pump(t, const {});
    expect(find.text('March 2026'), findsWidgets);
    await _openDelete(t);
    expect(find.text('Delete this climb?'), findsOneWidget);
    expect(find.text('You cannot undo this.'), findsOneWidget);
    await t.tap(find.text('Cancel'));
    await t.pumpAndSettle();
    expect(deleted, isEmpty);
  });

  testWidgets('with photos: warns about photos; confirm deletes that climb', (t) async {
    final deleted = await _pump(t, const {'a': 2});
    await _openDelete(t);
    expect(find.textContaining('also deletes its 2 photos'), findsOneWidget);
    await t.tap(find.text('Delete climb').last);
    await t.pumpAndSettle();
    expect(deleted.single.id, 'a');
  });
}
