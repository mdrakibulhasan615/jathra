// T-036 wiring: MountainPage loads from AppServices.peaks + places (drift in memory) and saves climbs.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/app/bootstrap.dart' show AppServices;
import 'package:summit_tracker/app/mountains/climb_sheet.dart';
import 'package:summit_tracker/app/mountains/mountain_page.dart';
import 'package:summit_tracker/data/data.dart';

import '../data/peaks_helpers.dart';
import 'helpers.dart';

void main() {
  setUpAll(loadAppFont);

  late AppDb db;
  late AppServices s;

  Future<void> open(WidgetTester t, String peakId, {Future<void> Function()? seed}) async {
    t.view.physicalSize = const Size(400, 1400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    db = AppDb.memory();
    addTearDown(db.close);
    await t.runAsync(() async {
      await PeaksRef.load(db, assetJson: peaksFixtureV1());
      final base = services(db, DriftPlacesRepository(db));
      s = AppServices(
        db: db,
        repo: base.repo,
        guest: base.guest,
        settings: base.settings,
        countryNames: const {...testNames, 'NPL': 'Nepal', 'CHN': 'China', 'CHE': 'Switzerland'},
      );
      await seed?.call();
    });
    await t.pumpWidget(host(s, Builder(builder: (c) => TextButton(
      onPressed: () => Navigator.of(c).push(MountainPage.route(peakId)), // no name: the page must load it
      child: const Text('open'),
    ))));
    await t.tap(find.text('open'));
    await _settle(t);
  }

  testWidgets('route still builds; loads name, height and Log a climb from the repo', (t) async {
    await open(t, pB);
    expect(find.byType(MountainPage), findsOneWidget);
    expect(find.text('Bravo'), findsOneWidget);
    expect(find.text('7,000 m'), findsOneWidget);
    expect(find.text('Log a climb'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Rank 1 in China')), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('climbs newest first; Log another climb when climbed', (t) async {
    await open(t, pA, seed: () async {
      await s.peaks.addClimb(pA, year: 2018);
      await s.peaks.addClimb(pA, year: 2024, month: 6);
    });
    expect(find.text('Alpha'), findsOneWidget);
    final newer = t.getTopLeft(find.textContaining('June 2024')).dy;
    final older = t.getTopLeft(find.text('2018')).dy;
    expect(newer < older, isTrue);
    expect(find.text('Log another climb'), findsOneWidget);
    expect(find.text('Log a climb'), findsNothing);
  });

  testWidgets('log first climb: stored, wishlist cleared, border offer marks the picked country only', (t) async {
    await open(t, pB, seed: () => s.peaks.addToWishlist(pB));
    await t.tap(find.text('Log a climb'));
    await _settle(t);
    await t.tap(find.text('Year').first);
    await _settle(t);
    await t.tap(find.text('2025').last);
    await _settle(t);
    await t.tap(find.text('Save climb'));
    await _settle(t);
    final climbs = (await t.runAsync(() => s.peaks.climbsFor(pB)))!;
    expect([for (final c in climbs) c.year], [2025]);
    expect(await t.runAsync(() => s.peaks.isWishlisted(pB)), isFalse);
    expect(find.text('Mark a country as Been?'), findsOneWidget);
    await t.tap(find.bySemanticsLabel('Mark Nepal as Been'));
    await _settle(t);
    expect((await t.runAsync(() => s.repo.get('NPL')))?.status, PlaceStatus.been);
    expect(await t.runAsync(() => s.repo.get('CHN')), isNull, reason: 'never auto-marks');
    expect(find.byType(ClimbSheet), findsNothing);
    expect(find.text('Log another climb'), findsOneWidget, reason: 'page reloads after save');
  });

  testWidgets('no offer when the country is already Been', (t) async {
    await open(t, pD, seed: () => s.repo.setStatus('CHE', PlaceStatus.been));
    await t.tap(find.text('Log a climb'));
    await _settle(t);
    await t.tap(find.text('Year').first);
    await _settle(t);
    await t.tap(find.text('2025').last);
    await _settle(t);
    await t.tap(find.text('Save climb'));
    await _settle(t);
    expect(find.textContaining('as Been?'), findsNothing);
    expect(find.byType(ClimbSheet), findsNothing);
  });
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await t.pump(const Duration(milliseconds: 100));
  }
  await t.pumpAndSettle();
}
