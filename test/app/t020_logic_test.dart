// T-020: search, stats text, country centres, territory stream, stats/settings/map wiring.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/app/app_scope.dart';
import 'package:summit_tracker/app/bootstrap.dart';
import 'package:summit_tracker/app/map/map_session.dart';
import 'package:summit_tracker/app/map/map_tab.dart';
import 'package:summit_tracker/app/map/map_tab_view.dart';
import 'package:summit_tracker/app/search/country_search.dart';
import 'package:summit_tracker/app/settings/credits_sheet.dart';
import 'package:summit_tracker/app/settings/settings_service.dart';
import 'package:summit_tracker/app/settings/settings_tab.dart';
import 'package:summit_tracker/app/stats/stats_tab.dart';
import 'package:summit_tracker/data/data.dart';
import 'package:summit_tracker/design/design.dart';
import 'package:summit_tracker/m0/area_credit.dart';

import '../data/data_helpers.dart';
import 'fakes.dart';

const _names = {
  'MYS': 'Malaysia',
  'MLI': 'Mali',
  'MLT': 'Malta',
  'MWI': 'Malawi',
  'SOM': 'Somalia', // contains "mal", not a prefix
  'FRA': 'France',
};

AppServices services(AppDb db, PlacesRepository repo, {Map<String, CountryCenter> centers = const {}}) =>
    AppServices(
      db: db,
      repo: repo,
      guest: GuestService(db),
      settings: SettingsService(db),
      countryNames: _names,
      centers: centers,
    );

Widget host(AppServices s, Widget child) => MaterialApp(
  theme: buildTheme(Brightness.light),
  // Same wiring as MainApp: AppScope above the Navigator, so pushed routes see it.
  builder: (_, w) => ShatterTransition(
    mode: ThemeMode.light,
    onModeChanged: (_) {},
    child: AppScope(services: s, child: w!),
  ),
  home: Scaffold(body: child),
);

String text(WidgetTester t, String key) => t
    .widgetList<Text>(find.descendant(of: find.byKey(Key(key)), matching: find.byType(Text)))
    .last
    .data!;

/// Drift runs in the fake test zone: pump so its microtasks and zero timers run.
Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 5; i++) {
    await t.pump(const Duration(milliseconds: 10));
  }
}

/// Drift stream cleanup uses zero timers: pump while the DB closes.
Future<void> closeDb(WidgetTester t, AppDb db) async {
  final done = db.close();
  await settle(t);
  await done;
}

Future<void> setMeta(AppDb db, String k, String v) =>
    db.into(db.meta).insertOnConflictUpdate(MetaCompanion.insert(key: k, value: v));

Future<String?> meta(AppDb db, String k) async =>
    (await (db.select(db.meta)..where((m) => m.key.equals(k))).getSingleOrNull())?.value;

void main() {
  group('searchCountries', () {
    test('"Mal": prefix matches first (A-Z), then the rest', () {
      expect(searchCountries(_names, 'Mal').map((h) => h.name), [
        'Malawi',
        'Malaysia',
        'Mali',
        'Malta',
        'Somalia',
      ]);
    });
    test('case-insensitive and trimmed; returns the iso3', () {
      expect(searchCountries(_names, '  fRaN ').single, (iso3: 'FRA', name: 'France'));
    });
    test('empty or blank query gives []', () {
      expect(searchCountries(_names, ''), isEmpty);
      expect(searchCountries(_names, '   '), isEmpty);
    });
    test('no match gives []', () => expect(searchCountries(_names, 'xyz'), isEmpty));
    test('accents fold both ways', () {
      const n = {'CIV': "Côte d'Ivoire", 'STP': 'São Tomé and Principe', 'ALA': 'Åland', 'CUW': 'Curaçao'};
      expect(searchCountries(n, 'cote').single.iso3, 'CIV');
      expect(searchCountries(n, 'Sao Tome').single.iso3, 'STP');
      expect(searchCountries(n, 'aland').single.iso3, 'ALA');
      expect(searchCountries(n, 'curacao').single.iso3, 'CUW');
      expect(searchCountries(n, 'Côte').single.iso3, 'CIV');
    });
  });

  group('StatsText.build', () {
    StatsText b(int n, int total, [int cont = 0]) =>
        StatsText.build(Stats(countries: n, total: total, continents: cont));
    test('countries and percent', () {
      expect(b(0, 197).percent, '0%');
      expect(b(0, 197).countries, '0 of 197');
      expect(b(1, 197).percent, '<1%');
      expect(b(12, 197).percent, '6%');
      expect(b(196, 197).percent, '99%');
      expect(b(197, 197).percent, '100%');
      expect(b(0, 0).percent, '0%');
    });
    test('continents text', () => expect(b(5, 197, 3).continents, '3 of 6'));
  });

  group('parseCountryCenters', () {
    test('valid', () {
      expect(parseCountryCenters('{"MYS":[113.8,2.5,3.5]}'), {'MYS': (lon: 113.8, lat: 2.5, zoom: 3.5)});
    });
    test('bad shape throws FormatException', () {
      for (final bad in ['[]', '{"MYS":[1,2]}', '{"MYS":"x"}', '{"MYS":[200,0,3]}']) {
        expect(() => parseCountryCenters(bad), throwsFormatException, reason: bad);
      }
    });
    test('asset: same keys as countries.v1.json, values in range', () {
      final rows = jsonDecode(File('assets/geo/countries.v1.json').readAsStringSync()) as List;
      final c = parseCountryCenters(File('assets/geo/country_centers.v1.json').readAsStringSync());
      expect(c.keys.toSet(), {for (final r in rows) (r as Map)['iso3']});
      for (final v in c.values) {
        expect(v.lon, inInclusiveRange(-180, 180));
        expect(v.lat, inInclusiveRange(-90, 90));
        expect(v.zoom, inInclusiveRange(2, 7));
      }
    });
    test('bootstrap: a bad centres asset is a soft failure', () async {
      final s = await bootstrap(
        openDb: AppDb.memory,
        loadCountriesJson: () async => fullFixture(),
        loadCentersJson: () async => throw const FormatException('x'),
      );
      expect(s.centers, isEmpty);
      expect(s.countryNames, isNotEmpty);
      await s.db.close();
    });
  });

  test('watchIncludeTerritories: false at start, true after set', () async {
    final db = await memDb();
    final s = SettingsService(db);
    final got = s.watchIncludeTerritories().take(2).toList();
    await Future<void>.delayed(Duration.zero);
    await s.setIncludeTerritories(true);
    expect(await got, [false, true]);
    await db.close();
  });

  test('credits fallback has the Natural Earth line once only', () {
    expect(creditBody(null), isNot(contains('Natural Earth')));
    expect(creditBody(areaCredit), isNot(contains('Natural Earth')));
    expect(creditBody('Loaded text'), 'Loaded text');
  });

  testWidgets('stats tab: been + lived count, wishlist not; switch; ATA never; deleteAll', (t) async {
    final db = await memDb(countries: fullFixture());
    final repo = DriftPlacesRepository(db);
    Future<void> run(Future<void> Function() f) async {
      await f();
      await settle(t);
    }

    await t.pumpWidget(host(services(db, repo), const StatsTab()));
    await run(() async {
      await repo.setStatus('u000', PlaceStatus.been);
      await repo.setStatus('u001', PlaceStatus.lived);
      await repo.setStatus('u002', PlaceStatus.wishlist);
      await repo.setStatus('ATA', PlaceStatus.been);
    });
    expect(text(t, 'stats-countries'), '2 of 197');
    expect(text(t, 'stats-continents'), '2 of 6');

    await run(() => SettingsService(db).setIncludeTerritories(true));
    expect(text(t, 'stats-countries'), '2 of 201', reason: '4 territories, no Antarctica');

    await run(repo.deleteAll);
    expect(text(t, 'stats-countries'), '0 of 201');
    expect(text(t, 'stats-percent'), '0%');

    await t.pumpWidget(const SizedBox());
    await closeDb(t, db);
  });

  testWidgets('map tab: search "Mal" -> Malaysia focuses the map and opens the sheet', (t) async {
    final flat = FakeProbe();
    final db = AppDb.memory();
    final session = MapSession(flatFactory: () => flat, globeFactory: FakeProbe.new, knownIds: _names.keys.toSet());
    addTearDown(session.dispose);
    final c = parseCountryCenters(File('assets/geo/country_centers.v1.json').readAsStringSync());
    await t.pumpWidget(host(services(db, FakeRepo(), centers: c), MapTab(session: session)));

    await t.tap(find.bySemanticsLabel('Search countries'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'Mal');
    await t.pump();
    await t.tap(find.text('Malaysia'));
    await t.pumpAndSettle();

    expect(flat.focused, hasLength(1));
    expect(flat.focused.single[0], closeTo(113.8, 0.1));
    expect(flat.focused.single[1], closeTo(2.5, 0.1));
    expect(flat.focused.single[2], inInclusiveRange(2, 7));
    expect(find.byKey(const Key('country-sheet-MYS')), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await closeDb(t, db);
  });

  testWidgets('map tab: a fast double tap on search opens one search page', (t) async {
    final db = AppDb.memory();
    final session = MapSession(flatFactory: FakeProbe.new, globeFactory: FakeProbe.new, knownIds: _names.keys.toSet());
    addTearDown(session.dispose);
    await t.pumpWidget(host(services(db, FakeRepo()), MapTab(session: session)));
    // Two calls in one frame: a real tap cannot hit the button twice in a test.
    final onSearch = t.widget<MapTabView>(find.byType(MapTabView)).onSearch!;
    onSearch();
    onSearch();
    await t.pumpAndSettle();
    expect(find.byType(TextField, skipOffstage: false), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await closeDb(t, db);
  });

  testWidgets('map tab: a pick with no centre opens the sheet with no camera move', (t) async {
    final flat = FakeProbe();
    final db = AppDb.memory();
    final session = MapSession(flatFactory: () => flat, globeFactory: FakeProbe.new, knownIds: _names.keys.toSet());
    addTearDown(session.dispose);
    await t.pumpWidget(host(services(db, FakeRepo()), MapTab(session: session)));
    await t.tap(find.bySemanticsLabel('Search countries'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'Fran');
    await t.pump();
    await t.tap(find.text('France'));
    await t.pumpAndSettle();
    expect(flat.focused, isEmpty);
    expect(find.byKey(const Key('country-sheet-FRA')), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await closeDb(t, db);
  });

  testWidgets('settings: Cancel keeps rows; Delete clears marks and prompt keys only', (t) async {
    t.view.physicalSize = const Size(800, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final db = await memDb(countries: fullFixture());
    final repo = DriftPlacesRepository(db);
    final flat = FakeProbe();
    final session = MapSession(flatFactory: () => flat, globeFactory: FakeProbe.new, knownIds: {'u000'});
    addTearDown(session.dispose);
    await (() async {
      await repo.setStatus('u000', PlaceStatus.been);
      await repo.setAreaStatus('u000_1', 'u000', PlaceStatus.been);
      await setMeta(db, 'theme_mode', 'dark');
      await setMeta(db, 'include_territories', 'true');
      await setMeta(db, 'entries_at_dismiss', '2');
      await setMeta(db, 'backup_prompt_dismissed_at', '2026-01-01');
    })();
    await t.pumpWidget(
      host(
        services(db, repo),
        // The map tab sits under the settings tab: it must get the empty mark map.
        Stack(children: [MapTab(session: session), const Positioned.fill(child: SettingsTab())]),
      ),
    );
    await settle(t);
    expect(flat.marks, isNotEmpty);
    expect(find.byType(ThemeSwitch), findsOneWidget);

    await t.tap(find.byKey(const Key('delete-all')));
    await t.pumpAndSettle();
    await t.tap(find.text('Cancel'));
    await t.pumpAndSettle();
    expect(await db.select(db.places).get(), hasLength(1));

    await t.tap(find.byKey(const Key('delete-all')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('delete-all-confirm')));
    await settle(t);
    expect(find.text('All marks deleted.'), findsOneWidget);
    await (() async {
      expect(await db.select(db.places).get(), isEmpty);
      expect(await db.select(db.areaMarks).get(), isEmpty);
      expect(await meta(db, 'entries_at_dismiss'), isNull);
      expect(await meta(db, 'backup_prompt_dismissed_at'), isNull);
      expect(await meta(db, 'theme_mode'), 'dark');
      expect(await meta(db, 'include_territories'), 'true');
    })();
    expect(flat.marks, isEmpty);

    await t.pumpWidget(const SizedBox());
    await closeDb(t, db);
  });

  testWidgets('settings: the credits sheet shows the credit text', (t) async {
    final db = AppDb.memory();
    await t.pumpWidget(host(services(db, FakeRepo()), const SettingsTab()));
    await t.pump();
    await t.tap(find.text('Credits and map info'));
    await t.pumpAndSettle();
    expect(find.byType(CreditsSheetView), findsOneWidget);
    expect(find.text('Country shapes: Natural Earth (public domain).'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await closeDb(t, db);
  });

  // Tester, T-020: error paths (Plan edge cases: deleteAll fails; stats stream fails).
  testWidgets('settings: a failed delete shows the fixed text and no error detail', (t) async {
    t.view.physicalSize = const Size(800, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final db = AppDb.memory();
    await t.pumpWidget(host(services(db, _FailRepo()), const SettingsTab()));
    await t.pump();
    await t.tap(find.byKey(const Key('delete-all')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('delete-all-confirm')));
    await settle(t);
    expect(find.text('Not deleted. Try again.'), findsOneWidget);
    expect(find.textContaining('secret-detail'), findsNothing);
    expect(find.text('All marks deleted.'), findsNothing);
    await t.pumpWidget(const SizedBox());
    await closeDb(t, db);
  });

  testWidgets('stats tab: a stream error shows the fixed text, values stay "–"', (t) async {
    final db = AppDb.memory();
    await t.pumpWidget(host(services(db, _FailRepo()), const StatsTab()));
    await settle(t);
    expect(find.text('Stats did not load. Try again later.'), findsOneWidget);
    expect(text(t, 'stats-countries'), '–');
    expect(find.textContaining('secret-detail'), findsNothing);
    await t.pumpWidget(const SizedBox());
    await closeDb(t, db);
  });
}

class _FailRepo extends FakeRepo {
  @override
  Future<void> deleteAll() async => throw StateError('secret-detail');
  @override
  Stream<Stats> watchStats({bool includeTerritories = false}) => Stream.error(StateError('secret-detail'));
}
