// T-035: no RenderFlex overflow in any Mountains state at 360 / 412 dp and text scale 1.0 / 1.3.
// Also: the rank column fits the widest rank of the shown list in every scope (100 must not show "10").
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/app/mountains/mountains_tab_view.dart';
import 'package:summit_tracker/app/shell.dart';
import 'package:summit_tracker/data/db/app_db.dart' show Peak;
import 'package:summit_tracker/data/peaks_repository.dart';
import 'package:summit_tracker/design/design.dart';

import 'helpers.dart';

Peak _p(int i, String name, int h, String? range) => Peak(id: 'peak:Q$i', name: name, height: h, lat: 0, lon: 0, range: range);

/// Scope sizes: World 3,324, Continent 1,299, Country 150. The last peak of each scope is "Zed Peak".
List<RankedPeak> _scope(int n) => [
      for (var i = 1; i <= n; i++)
        RankedPeak(
          _p(i, i == n ? 'Zed Peak' : 'Gunung Tahan Selatan $i', 8849 - i, i.isEven ? 'Mahalangur Himal Long Range Name' : null),
          i,
        ),
    ];

final _opened = <String>[];
final _world = _scope(3324), _continent = _scope(1299), _country = _scope(150);

Map<String, List<String>> get _countriesOf => {
      for (var i = 1; i <= 3324; i++) 'peak:Q$i': i % 3 == 0 ? ['BIH', 'COD', 'NPL'] : ['NPL'],
    };
const _names = {'NPL': 'Nepal', 'BIH': 'Bosnia and Herzegovina', 'COD': 'Democratic Republic of the Congo'};

List<ChallengeItem> _challenges() => [
      for (final (id, done, total) in const [('seven', 1, 7), ('8000', 14, 14), ('hp', 123, 197), ('my10', 10, 10)])
        ChallengeItem(
          id: id,
          title: challengeText[id]!.$1,
          blurb: challengeText[id]!.$2,
          done: done,
          total: total,
          complete: done == total,
          note: id == 'seven' ? 'Two lists exist (Bass, Messner); the one with more climbs counts' : null,
          entries: [
            for (final r in _world.take(12))
              (peakId: r.peak.id, name: r.peak.name, sub: 'Bosnia and Herzegovina, Nepal · ${fmtInt(r.peak.height)} m', climbed: r.rank.isOdd),
          ],
        ),
    ];

Future<void> _pump(WidgetTester t, double width, double scale) async {
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = Size(width, 800);
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(
    theme: buildTheme(),
    builder: (c, w) => MediaQuery(
      data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale), padding: const EdgeInsets.only(top: 40, bottom: 24)),
      child: w!,
    ),
    home: Shell(
      initialIndex: 1,
      mapTab: const SizedBox.expand(),
      mountainsTab: MountainsTabView(
        loadScope: (s) async => switch (s.key) {
          'world' => _world,
          'continent:Asia' => _continent,
          _ => _country,
        },
        countriesOf: _countriesOf,
        countryNames: _names,
        climbed: {for (var i = 1; i <= 3324; i += 2) 'peak:Q$i'},
        challenges: _challenges(),
        onOpenPeak: _opened.add, // T-036 page needs AppScope; its overflow is checked in t036_overflow_test
      ),
      statsTab: const SizedBox(),
      settingsTab: const SizedBox(),
    ),
  ));
  await t.pumpAndSettle();
}

Future<void> _close(WidgetTester t, String sheetTitle) async {
  Navigator.of(t.element(find.text(sheetTitle).last)).pop();
  await t.pumpAndSettle();
}

Finder _field(String label) =>
    find.descendant(of: find.ancestor(of: find.text(label), matching: find.byType(Column)).first, matching: find.byType(TextField));

/// Rank text fully shown: one line, not cut.
void _rankFits(WidgetTester t, String rank) {
  final p = t.renderObject<RenderParagraph>(find.text(rank));
  expect(p.didExceedMaxLines, isFalse, reason: 'rank $rank is cut');
}

void main() {
  setUpAll(loadAppFont);

  test('heightInput: limits, out of range, min > max', () {
    expect(heightInput('', '', 100, 900), (min: null, max: null, minError: null, maxError: null));
    expect(heightInput('50', '', 100, 900).minError, 'Lowest here is 100');
    expect(heightInput('', '1000', 100, 900).maxError, 'Highest here is 900');
    expect(heightInput('500', '400', 100, 900).maxError, 'Must be at least min');
    expect(heightInput('400', '500', 100, 900), (min: 400, max: 500, minError: null, maxError: null));
  });

  testWidgets('typed min/max height: limits as hints, bad input rejected, list filtered', (t) async {
    await _pump(t, 360, 1.3);
    await t.ensureVisible(find.text('Height, range'));
    await t.pumpAndSettle();
    await t.tap(find.text('Height, range'));
    await t.pumpAndSettle();
    // World fixture: heights 5,525 (rank 3,324) .. 8,848 (rank 1).
    expect(find.text('From 5,525'), findsOneWidget);
    expect(find.text('To 8,848'), findsOneWidget);

    await t.enterText(_field('Min height (m)'), '100');
    await t.pumpAndSettle();
    expect(find.text('Lowest here is 5,525'), findsOneWidget);
    await t.enterText(_field('Max height (m)'), '9000');
    await t.pumpAndSettle();
    expect(find.text('Highest here is 8,848'), findsOneWidget);
    expect(find.text('Height, range'), findsOneWidget); // nothing applied

    await t.enterText(_field('Min height (m)'), '8000');
    await t.enterText(_field('Max height (m)'), '7000');
    await t.pumpAndSettle();
    expect(find.text('Must be at least min'), findsOneWidget);
    expect(find.text('8,000 m+'), findsOneWidget); // a bound with an error is not applied

    await t.enterText(_field('Max height (m)'), '8840');
    await t.pumpAndSettle();
    expect(find.text('Must be at least min'), findsNothing);
    expect(find.text('8,000–8,840 m'), findsOneWidget);
    await _close(t, 'Filter peaks');
    // Rank 9 = 8,840 m is the first row; 8,848 m (rank 1) is filtered out.
    expect(find.textContaining('Rank of 3,324 peaks'), findsOneWidget);
    expect(find.text('8,840 m', findRichText: true), findsOneWidget);
    expect(find.text('8,848 m', findRichText: true), findsNothing);
    expect(t.takeException(), isNull);
  });

  for (final width in const [360.0, 412.0]) {
    for (final scale in const [1.0, 1.3]) {
      testWidgets('no overflow in any Mountains state: $width dp, text ${scale}x', (t) async {
        final errors = <String>[];
        final old = FlutterError.onError;
        FlutterError.onError = (d) => errors.add(d.toString().split('\n').take(12).join('\n'));
        try {
          await _pump(t, width, scale);
          _rankFits(t, '1'); // World list
          // Rank info sheet.
          await t.tap(find.bySemanticsLabel('How ranks work'));
          await t.pumpAndSettle();
          await _close(t, 'How ranks work');
          // Filters sheet.
          await t.ensureVisible(find.text('Height, range'));
          await t.pumpAndSettle();
          await t.tap(find.text('Height, range'));
          await t.pumpAndSettle();
          // Typed height fields with both error messages, then a valid pair.
          await t.enterText(_field('Min height (m)'), '100');
          await t.enterText(_field('Max height (m)'), '9999');
          await t.pumpAndSettle();
          await t.enterText(_field('Min height (m)'), '8000');
          await t.enterText(_field('Max height (m)'), '7000');
          await t.pumpAndSettle();
          await t.enterText(_field('Max height (m)'), '');
          await t.enterText(_field('Min height (m)'), '');
          await t.pumpAndSettle();
          await t.tap(find.text('Mahalangur Himal Long Range Name').last);
          await t.pumpAndSettle();
          await _close(t, 'Filter peaks');
          // Continent scope sheet + list (1,299 peaks).
          await t.ensureVisible(find.text('Continent'));
          await t.pumpAndSettle();
          await t.tap(find.text('Continent'));
          await t.pumpAndSettle();
          await t.tap(find.text('Asia'));
          await t.pumpAndSettle();
          await t.scrollUntilVisible(find.text('100'), 600, scrollable: find.byType(Scrollable).last);
          _rankFits(t, '100');
          await t.enterText(find.byType(TextField), 'zed');
          await t.pumpAndSettle();
          _rankFits(t, '1,299');
          await t.enterText(find.byType(TextField), '');
          await t.pumpAndSettle();
          // Country scope sheet + list (150 peaks).
          await t.ensureVisible(find.text('Country'));
          await t.pumpAndSettle();
          await t.tap(find.text('Country'));
          await t.pumpAndSettle();
          await t.enterText(find.descendant(of: find.bySemanticsLabel('Search countries'), matching: find.byType(TextField)), 'zzz');
          await t.pumpAndSettle(); // empty-result text
          await t.enterText(find.descendant(of: find.bySemanticsLabel('Search countries'), matching: find.byType(TextField)), '');
          await t.pumpAndSettle();
          await t.tap(find.widgetWithText(ListRow, 'Democratic Republic of the Congo'));
          await t.tap(find.widgetWithText(ListRow, 'Bosnia and Herzegovina'));
          await t.tap(find.widgetWithText(ListRow, 'Nepal'));
          await t.pumpAndSettle();
          await t.tap(find.text('Done'));
          await t.pumpAndSettle();
          expect(find.text('Bosnia and Herzegovina +2'), findsOneWidget);
          await t.scrollUntilVisible(find.text('120'), 600, scrollable: find.byType(Scrollable).last);
          _rankFits(t, '120');
          // Empty search + request row.
          await t.enterText(find.byType(TextField), 'no such mountain anywhere at all');
          await t.pumpAndSettle();
          expect(find.text('Request this peak'), findsOneWidget);
          await t.enterText(find.byType(TextField), '');
          await t.pumpAndSettle();
          // Challenges cards + ticked sheet.
          await t.tap(find.text('Challenges · 4'));
          await t.pumpAndSettle();
          await t.tap(find.text('Country high points'));
          await t.pumpAndSettle();
          await _close(t, 'Country high points');
          // Tap opens a peak (page itself: t036_overflow_test).
          _opened.clear();
          await t.tap(find.text('Peaks'));
          await t.pumpAndSettle();
          await t.tap(find.textContaining('Gunung Tahan Selatan').first);
          await t.pumpAndSettle();
          expect(_opened, hasLength(1));
        } finally {
          FlutterError.onError = old;
        }
        expect(errors, isEmpty, reason: errors.join('\n----\n'));
      });
    }
  }
}
