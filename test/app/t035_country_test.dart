// T-035 Country sheet: search (case + accent blind), multi-select, merged ranks (D-003), chip labels.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/app/mountains/mountains_tab_view.dart';
import 'package:summit_tracker/data/data.dart';
import 'package:summit_tracker/design/design.dart';

import '../data/peaks_helpers.dart';
import 'helpers.dart';

const _names = {'NPL': 'Nepal', 'CHN': 'China', 'CHE': 'Switzerland', 'AUS': 'Australia', 'IDN': 'Indonesia'};

List<(String, int)> _ranks(List<RankedPeak> l) => [for (final r in l) (r.peak.id, r.rank)];

void main() {
  setUpAll(loadAppFont);

  test('nameMatches: whole name starts with the query', () {
    expect(nameMatches('Armenia', 'm'), isFalse);
    expect(nameMatches('Isle of Man', 'm'), isFalse);
    expect(nameMatches('Cho Oyu', 'o'), isFalse);
    expect(nameMatches('Mali', 'm'), isTrue);
    expect(nameMatches("Côte d'Ivoire", 'cote'), isTrue);
    expect(nameMatches('Anything', ''), isTrue);
  });

  test('foldName and countryChipLabel', () {
    expect(foldName("Côte d'Ivoire"), "cote d'ivoire");
    expect(countryChipLabel([]), 'Country');
    expect(countryChipLabel(['Albania']), 'Albania');
    expect(countryChipLabel(['Albania', 'Nepal', 'Peru']), 'Albania +2');
    expect(countryChipLabel(['Albania', 'Chile', 'Nepal', 'Peru']), '4 countries');
  });

  test('mergeRanks: one country equals stored ranks; several: border peak once, ties share a rank', () async {
    final db = AppDb.memory();
    addTearDown(db.close);
    await PeaksRef.load(db, assetJson: peaksFixtureV1());
    final repo = DriftPeaksRepository(db);
    for (final c in ['NPL', 'CHN', 'CHE', 'AUS', 'IDN']) {
      final stored = await repo.rankedPeaks(PeakScope.country(c));
      expect(_ranks(mergeRanks([stored])), _ranks(stored), reason: c);
    }
    final merged = mergeRanks([
      for (final c in ['NPL', 'CHN', 'CHE']) await repo.rankedPeaks(PeakScope.country(c)),
    ]);
    // Bravo is in NPL and CHN: once. Charlie/Bravo 7,000 m share #2 (prominence orders them); Delta/Echo share #4.
    expect(_ranks(merged), [(pA, 1), (pC, 2), (pB, 2), (pD, 4), (pE, 4), (pF, 6)]);
  });

  testWidgets('country sheet: search, empty text, tick two, Done merges; Clear + Done = World', (t) async {
    t.view.physicalSize = const Size(360, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final db = AppDb.memory();
    addTearDown(db.close);
    late DriftPeaksRepository repo;
    late Map<String, List<String>> countries;
    await t.runAsync(() async {
      await PeaksRef.load(db, assetJson: peaksFixtureV1());
      repo = DriftPeaksRepository(db);
      countries = await repo.peakCountries();
    });
    await t.pumpWidget(MaterialApp(
      theme: buildTheme(),
      home: MountainsTabView(
        loadScope: repo.rankedPeaks,
        countriesOf: countries,
        countryNames: _names,
        climbed: const {},
        onOpenPeak: (_) {},
      ),
    ));
    Future<void> settle() async {
      for (var i = 0; i < 5; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await t.pump();
      }
      await t.pumpAndSettle();
    }

    await settle();
    await t.ensureVisible(find.text('Country'));
    await t.tap(find.text('Country'));
    await settle();
    final search = find.descendant(of: find.bySemanticsLabel('Search countries'), matching: find.byType(TextField));
    await t.enterText(search, 'SWI');
    await t.pump();
    expect(find.widgetWithText(ListRow, 'Switzerland'), findsOneWidget);
    expect(find.widgetWithText(ListRow, 'Nepal'), findsNothing);
    await t.enterText(search, 'zzz');
    await t.pump();
    expect(find.text('No country named "zzz" has peaks in Jathra.'), findsOneWidget);
    await t.enterText(search, '');
    await t.pump();
    await t.tap(find.widgetWithText(ListRow, 'Nepal'));
    await t.tap(find.widgetWithText(ListRow, 'China'));
    await t.pump();
    expect(find.bySemanticsLabel('Nepal, selected'), findsOneWidget);
    await t.tap(find.text('Done'));
    await settle();
    expect(find.text('China +1'), findsOneWidget);
    expect(find.textContaining('Rank across 2 countries, of 3 peaks in Jathra'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'^Bravo, .* rank 2$')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'^Charlie, .* rank 2$')), findsOneWidget);

    // One country keeps its stored rank: Bravo is #1 in China.
    await t.tap(find.text('China +1'));
    await settle();
    await t.tap(find.widgetWithText(ListRow, 'Nepal'));
    await t.tap(find.text('Done'));
    await settle();
    expect(find.text('China'), findsOneWidget);
    expect(find.textContaining('China rank, of 1 peaks in Jathra'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'^Bravo, .* rank 1$')), findsOneWidget);

    await t.tap(find.text('China'));
    await settle();
    await t.tap(find.text('Clear'));
    await t.pump();
    await t.tap(find.text('Done'));
    await settle();
    expect(find.text('Country'), findsOneWidget);
    expect(find.textContaining('Rank of 8 peaks in Jathra'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
