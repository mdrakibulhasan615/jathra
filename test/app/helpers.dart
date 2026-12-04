// Shared test helpers for test/app. No main: test files must not import other *_test.dart files.
import 'dart:io';

import 'package:flutter/services.dart' show ByteData, FontLoader;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/app/app_scope.dart';
import 'package:summit_tracker/app/backup/backup_banner.dart';
import 'package:summit_tracker/app/bootstrap.dart';
import 'package:summit_tracker/app/map/map_session.dart' show MapLook;
import 'package:summit_tracker/app/map/map_tab_view.dart';
import 'package:summit_tracker/app/quick_pick/quick_pick_page.dart';
import 'package:summit_tracker/app/search/country_search.dart' show CountryHit;
import 'package:summit_tracker/app/settings/settings_service.dart';
import 'package:summit_tracker/data/data.dart';
import 'package:summit_tracker/design/design.dart';

/// Loads the bundled Outfit (200-500) and Phosphor Light fonts. The test font is wider and overflows fixed layouts,
/// and icons need real glyphs in screenshots. Runs from the project root (flutter test does).
Future<void> loadAppFont() async {
  Future<ByteData> read(String f) async => ByteData.sublistView(File('fonts/$f').readAsBytesSync());
  final outfit = FontLoader(TextStyles.family);
  for (final w in [200, 300, 400, 500]) {
    outfit.addFont(read('Outfit-$w.ttf'));
  }
  await outfit.load();
  await (FontLoader('PhosphorLight')..addFont(read('Phosphor-Light.ttf'))).load();
}

// ---- Services and DB (from t020_logic_test) ----

const testNames = {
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
      countryNames: testNames,
      centers: centers,
    );

Widget host(AppServices s, Widget child) => MaterialApp(
  theme: buildTheme(),
  // Same wiring as MainApp: AppScope above the Navigator, so pushed routes see it.
  builder: (_, w) => AppScope(services: s, child: w!),
  home: Scaffold(body: child),
);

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

// ---- Views (from t020_views_test) ----

/// Same theme as MainApp (dark only), with a fixed text scale.
Widget app(Widget home, {double scale = 1}) => MaterialApp(
  theme: buildTheme(),
  builder: (ctx, w) => MediaQuery(
    data: MediaQuery.of(ctx).copyWith(textScaler: TextScaler.linear(scale)),
    child: w!,
  ),
  home: home,
);

void small(WidgetTester t) {
  t.view.physicalSize = const Size(360, 640);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  t.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

/// Every tap target is at least 48 x 48 (Flutter's Android guideline check).
Future<void> expectTargets(WidgetTester t) async {
  final h = t.ensureSemantics();
  await expectLater(t, meetsGuideline(androidTapTargetGuideline));
  h.dispose();
}

const _searchNames = {'MYS': 'Malaysia', 'MLI': 'Mali', 'MLT': 'Malta', 'MWI': 'Malawi'};

List<CountryHit> fakeSearch(String q) => [
  for (final e in _searchNames.entries)
    if (e.value.toLowerCase().contains(q.toLowerCase())) (iso3: e.key, name: e.value),
];

// ---- Quick pick, banner, share text (from t021_views_test) ----

const List<QuickPickSection> sampleSections = [
  (continent: 'Africa', rows: [(iso3: 'EGY', name: 'Egypt'), (iso3: 'KEN', name: 'Kenya'), (iso3: 'MAR', name: 'Morocco')]),
  (
    continent: 'Asia',
    rows: [
      (iso3: 'IDN', name: 'Indonesia'),
      (iso3: 'JPN', name: 'Japan'),
      (iso3: 'MYS', name: 'Malaysia'),
      (iso3: 'SGP', name: 'Singapore'),
      (iso3: 'THA', name: 'Thailand'),
    ],
  ),
  (
    continent: 'Europe',
    rows: [(iso3: 'FRA', name: 'France'), (iso3: 'ISL', name: 'Iceland'), (iso3: 'ITA', name: 'Italy')],
  ),
];

const sampleExisting = {'MYS': PlaceStatus.lived, 'ISL': PlaceStatus.wishlist, 'JPN': PlaceStatus.been};

const sampleText = StatsText(countries: '12 of 197', percent: '6%', continents: '4 of 6');

Widget quickPick({
  Set<String> picked = const {},
  ValueChanged<String>? onToggle,
  VoidCallback? onSkip,
  VoidCallback? onDone,
  bool busy = false,
}) => QuickPickView(
  sections: sampleSections,
  existing: sampleExisting,
  picked: picked,
  onToggle: onToggle ?? (_) {},
  onSkip: onSkip ?? () {},
  onDone: onDone ?? () {},
  busy: busy,
);

Widget mapWithBanner(VoidCallback onNotNow) => MapTabView(
  mapSlot: const ColoredBox(color: Color(0xFFB8C4D0)),
  look: ValueNotifier(MapLook.flat),
  onMapChoice: () {},
  onSearch: () {},
  banner: BackupBanner(entries: 10, onNotNow: onNotNow),
);
