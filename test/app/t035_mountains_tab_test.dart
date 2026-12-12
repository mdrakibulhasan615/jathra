// T-035 wiring: MountainsTab feeds the view from AppServices.peaks; climbed ticks reload when the tab is shown.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/app/bootstrap.dart' show AppServices;
import 'package:summit_tracker/app/mountains/mountain_page.dart';
import 'package:summit_tracker/app/mountains/mountains_tab.dart';
import 'package:summit_tracker/app/shell.dart';
import 'package:summit_tracker/data/data.dart';
import 'package:summit_tracker/design/design.dart';

import '../data/peaks_helpers.dart';
import 'helpers.dart';

void main() {
  setUpAll(loadAppFont);

  testWidgets('loads ranks, ticks climbs on show, challenges, row opens the mountain page', (t) async {
    t.view.physicalSize = const Size(360, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final db = AppDb.memory();
    addTearDown(db.close);
    late AppServices s;
    await t.runAsync(() async {
      await PeaksRef.load(db, assetJson: peaksFixtureV1());
      s = services(db, DriftPlacesRepository(db));
      await s.peaks.addClimb(pA, year: 2020);
    });
    await t.pumpWidget(host(
      s,
      const Shell(mapTab: SizedBox.expand(), mountainsTab: MountainsTab(), statsTab: SizedBox(), settingsTab: SizedBox()),
    ));
    Future<void> settle() async {
      for (var i = 0; i < 5; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await t.pump();
      }
    }

    await t.tap(find.descendant(of: find.byType(BottomPill), matching: find.text('Mountains')));
    await settle();
    expect(find.textContaining('Rank of 8 peaks in Jathra'), findsOneWidget);
    expect(find.textContaining('1 climbed'), findsOneWidget);

    // A climb added while the tab is hidden shows after the tab is shown again.
    await t.tap(find.descendant(of: find.byType(BottomPill), matching: find.text('Stats')));
    await t.pumpAndSettle();
    await t.runAsync(() => s.peaks.addClimb(pB, year: 2021));
    await t.tap(find.descendant(of: find.byType(BottomPill), matching: find.text('Mountains')));
    await settle();
    expect(find.textContaining('2 climbed'), findsOneWidget);

    await t.tap(find.textContaining('Challenges'));
    await settle();
    expect(find.bySemanticsLabel(RegExp(r'^The 8,000ers, 1 of 1 climbed, complete')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'^Seven Summits, 2 of 7 climbed')), findsOneWidget);

    await t.tap(find.text('Peaks'));
    await settle();
    await t.tap(find.text('Bravo'));
    await settle();
    await t.pumpAndSettle();
    expect(find.byType(MountainPage), findsOneWidget);
    expect(t.widget<MountainPage>(find.byType(MountainPage)).name, 'Bravo');
    expect(t.takeException(), isNull);
  });

  testWidgets('challenge load error shows Try again; retry loads the list', (t) async {
    t.view.physicalSize = const Size(360, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final db = AppDb.memory();
    addTearDown(db.close);
    final peaks = _FlakyPeaks(db);
    late AppServices s;
    await t.runAsync(() async {
      await PeaksRef.load(db, assetJson: peaksFixtureV1());
      final base = services(db, DriftPlacesRepository(db));
      s = AppServices(
        db: db,
        repo: base.repo,
        guest: base.guest,
        settings: base.settings,
        countryNames: base.countryNames,
        peaks: peaks,
      );
    });
    await t.pumpWidget(host(s, const MountainsTab()));
    Future<void> settle() async {
      for (var i = 0; i < 5; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await t.pump();
      }
    }

    await settle();
    await t.tap(find.textContaining('Challenges'));
    await settle();
    expect(find.text('Challenges did not load.'), findsOneWidget);
    expect(find.text('Loading challenges…'), findsNothing);

    peaks.fail = false;
    await t.tap(find.text('Try again'));
    await settle();
    expect(find.text('Challenges did not load.'), findsNothing);
    expect(find.bySemanticsLabel(RegExp(r'^Seven Summits, 0 of 7 climbed')), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}

class _FlakyPeaks extends DriftPeaksRepository {
  _FlakyPeaks(super.db);
  bool fail = true;

  @override
  Future<ChallengeProgress> challengeProgress(String id) =>
      fail ? Future.error(StateError('db down')) : super.challengeProgress(id);
}
