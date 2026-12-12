// T-040: summit stats (repo, view, tab wiring) and mountain data credits.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/app/bootstrap.dart' show AppServices;
import 'package:summit_tracker/app/settings/credits_sheet.dart';
import 'package:summit_tracker/app/stats/stats_tab.dart';
import 'package:summit_tracker/app/stats/stats_tab_view.dart';
import 'package:summit_tracker/data/data.dart';

import '../data/peaks_helpers.dart';
import 'helpers.dart';

String _text(WidgetTester t, String key) => t
    .widgetList<Text>(find.descendant(of: find.byKey(Key(key)), matching: find.byType(Text)))
    .map((w) => w.textSpan?.toPlainText() ?? w.data)
    .join('|');

Widget _view(StatsTabView v) => MaterialApp(home: Scaffold(body: v));

void main() {
  group('climbStats', () {
    late AppDb db;
    late DriftPeaksRepository repo;
    setUp(() async {
      db = AppDb.memory();
      await PeaksRef.load(db, assetJson: peaksFixtureV1());
      repo = DriftPeaksRepository(db);
    });
    tearDown(() => db.close());

    test('no climbs: zeros, no highest', () async {
      final s = await repo.climbStats();
      expect([s.summits, s.climbs, s.highest], [0, 0, null]);
    });

    test('distinct peaks, all live climbs, highest; deleted climbs ignored', () async {
      await repo.addClimb(pD, year: 2020);
      await repo.addClimb(pD, year: 2021);
      final top = await repo.addClimb(pA, year: 2022);
      var s = await repo.climbStats();
      expect([s.summits, s.climbs, s.highest?.id], [2, 3, pA]);
      await repo.deleteClimb(top.id);
      s = await repo.climbStats();
      expect([s.summits, s.climbs, s.highest?.id], [1, 2, pD]);
    });

    test('tie on height: name A-Z', () async {
      await repo.addClimb(pC, year: 2020); // Charlie 7000
      await repo.addClimb(pB, year: 2020); // Bravo 7000
      expect((await repo.climbStats()).highest?.name, 'Bravo');
    });
  });

  group('StatsTabView summit cards', () {
    testWidgets('values, name note and semantics', (t) async {
      t.view.physicalSize = const Size(400, 1600);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(_view(const StatsTabView(
        includeTerritories: false,
        summits: '7',
        climbs: '12',
        highest: '4,806 m',
        highestName: 'Mont Blanc',
      )));
      await t.pumpAndSettle();
      expect(_text(t, 'stats-summits'), contains('7'));
      expect(_text(t, 'stats-climbs'), contains('12'));
      expect(_text(t, 'stats-highest'), allOf(contains('4,806'), contains('Mont Blanc')));
      expect(find.bySemanticsLabel('Summits climbed: 7'), findsOneWidget);
      expect(find.bySemanticsLabel('Total climbs: 12'), findsOneWidget);
      expect(find.bySemanticsLabel('Highest summit: Mont Blanc, 4,806 m'), findsOneWidget);
    });

    testWidgets('empty: real zeros, highest dash and hint; not loaded: all dashes', (t) async {
      t.view.physicalSize = const Size(400, 1600);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(_view(const StatsTabView(includeTerritories: false, summits: '0', climbs: '0')));
      await t.pumpAndSettle();
      expect(_text(t, 'stats-summits'), contains('0'));
      expect(_text(t, 'stats-highest'), allOf(contains('–'), contains('Climb a peak to see it here.')));
      await t.pumpWidget(_view(const StatsTabView(includeTerritories: false)));
      await t.pumpAndSettle();
      for (final k in ['stats-summits', 'stats-climbs', 'stats-highest']) {
        expect(_text(t, k), contains('–'), reason: k);
      }
      expect(find.text('Climb a peak to see it here.'), findsNothing);
    });
  });

  testWidgets('StatsTab shows summit stats from the repository', (t) async {
    t.view.physicalSize = const Size(400, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final db = AppDb.memory();
    late final AppServices s;
    await t.runAsync(() async {
      await PeaksRef.load(db, assetJson: peaksFixtureV1());
      s = services(db, DriftPlacesRepository(db));
      await s.peaks.addClimb(pA, year: 2020);
      await s.peaks.addClimb(pA, year: 2021);
    });
    await t.pumpWidget(host(s, const StatsTab()));
    for (var i = 0; i < 5; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await t.pump();
    }
    expect(_text(t, 'stats-summits'), contains('1'));
    expect(_text(t, 'stats-climbs'), contains('2'));
    expect(_text(t, 'stats-highest'), allOf(contains('8,000'), contains('Alpha')));
    await t.pumpWidget(const SizedBox());
    await closeDb(t, db);
  });

  testWidgets('credits: Wikidata, Sentinel 2020, WorldDEM-30, liability', (t) async {
    await t.pumpWidget(const MaterialApp(home: Scaffold(body: CreditsSheetView())));
    await t.pumpAndSettle();
    for (final s in [
      'Mountain data: Wikidata (wikidata.org), CC0.',
      'Contains modified Copernicus Sentinel data 2020.',
      'produced using Copernicus WorldDEM-30 © DLR e.V. 2010-2014 and © Airbus Defence and Space GmbH 2014-2018',
      'do not incur any liability for any use of the Copernicus WorldDEM-30.',
    ]) {
      expect(find.textContaining(s), findsOneWidget, reason: s);
    }
  });
}
