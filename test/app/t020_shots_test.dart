// T-020 off-device screenshots. Skipped in the normal run.
// Run: flutter test test/app/t020_shots_test.dart --dart-define=SHOTS=true
// Output: .shots/t20_*.png (real Inter + MaterialIcons fonts).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart' show ByteData, FontLoader;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/app/search/country_search_page.dart';
import 'package:summit_tracker/app/settings/credits_sheet.dart';
import 'package:summit_tracker/app/settings/settings_tab_view.dart';
import 'package:summit_tracker/app/stats/stats_tab_view.dart';
import 'package:summit_tracker/design/design.dart';

import 't020_views_test.dart' show app, fakeSearch;

const _shots = bool.fromEnvironment('SHOTS');
final _key = GlobalKey();

Future<void> _font(String family, List<String> paths) async {
  final f = FontLoader(family);
  for (final p in paths) {
    f.addFont(Future.value(ByteData.sublistView(File(p).readAsBytesSync())));
  }
  await f.load();
}

/// Phone 412x915 at DPR 2.6, or 360x640 at DPR 2 for the 200% text image.
void _phone(WidgetTester t, {bool small = false}) {
  t.view.devicePixelRatio = small ? 2 : 2.6;
  t.view.physicalSize = small ? const Size(720, 1280) : const Size(1071.2, 2379);
  addTearDown(t.view.reset);
  t.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

Future<void> _pump(WidgetTester t, Widget home, {double scale = 1, ThemeMode mode = ThemeMode.light}) async {
  final c = ThemeController()..setMode(mode);
  addTearDown(c.dispose);
  await t.pumpWidget(RepaintBoundary(key: _key, child: app(home, scale: scale, theme: c)));
  await t.pumpAndSettle();
}

Future<void> _save(WidgetTester t, String name) async {
  await t.pumpAndSettle();
  expect(t.takeException(), isNull);
  final b = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await b.toImage(pixelRatio: t.view.devicePixelRatio);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('.shots/t20_$name.png')
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  });
}

Widget _opener(Future<void> Function(BuildContext) open) =>
    Builder(builder: (c) => Center(child: TextButton(onPressed: () => open(c), child: const Text('open'))));

Widget _settings({bool deleting = false}) => SettingsTabView(
  includeTerritories: false,
  onIncludeTerritories: (_) {},
  onCredits: () {},
  onDeleteAll: () {},
  deleting: deleting,
);

void main() {
  setUpAll(() async {
    if (!_shots) return;
    WidgetsApp.debugAllowBannerOverride = false; // no DEBUG ribbon in the shots
    await _font('Inter', [for (final n in ['Regular', 'Medium', 'SemiBold']) 'fonts/Inter-$n.ttf']);
    final root = Platform.environment['FLUTTER_ROOT'] ?? 'C:/dev/flutter';
    await _font('MaterialIcons', ['$root/bin/cache/artifacts/material_fonts/materialicons-regular.otf']);
  });

  Future<void> search(WidgetTester t, String? q, String name) async {
    _phone(t);
    await _pump(t, _opener((c) => pushCountrySearch(c, search: fakeSearch)));
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    if (q != null) await t.enterText(find.byType(TextField), q);
    await _save(t, name);
  }

  testWidgets('search empty', (t) => search(t, null, 'search_empty'), skip: !_shots);
  testWidgets('search Mal', (t) => search(t, 'Mal', 'search_mal'), skip: !_shots);
  testWidgets('search none', (t) => search(t, 'Atlantis', 'search_none'), skip: !_shots);

  testWidgets('stats values', (t) async {
    _phone(t);
    await _pump(t, const StatsTabView(countries: '12 of 197', percent: '6%', continents: '3 of 6', includeTerritories: false));
    await _save(t, 'stats_values');
  }, skip: !_shots);

  testWidgets('stats placeholder', (t) async {
    _phone(t);
    await _pump(t, const StatsTabView(includeTerritories: true));
    await _save(t, 'stats_placeholder');
  }, skip: !_shots);

  testWidgets('stats error', (t) async {
    _phone(t);
    await _pump(t, const StatsTabView(includeTerritories: false, error: 'Stats are not available. Try again later.'));
    await _save(t, 'stats_error');
  }, skip: !_shots);

  testWidgets('settings light', (t) async {
    _phone(t);
    await _pump(t, _settings());
    await _save(t, 'settings_light');
  }, skip: !_shots);

  testWidgets('settings dark', (t) async {
    _phone(t);
    await _pump(t, _settings(), mode: ThemeMode.dark);
    await _save(t, 'settings_dark');
  }, skip: !_shots);

  testWidgets('settings deleting', (t) async {
    _phone(t);
    await _pump(t, _settings(deleting: true));
    await t.ensureVisible(find.byKey(const Key('delete-all')));
    // The spinner never settles: pump frames, do not settle.
    await t.pump(const Duration(milliseconds: 300));
    final b = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    await t.runAsync(() async {
      final img = await b.toImage(pixelRatio: t.view.devicePixelRatio);
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      File('.shots/t20_settings_deleting.png').writeAsBytesSync(png!.buffer.asUint8List());
    });
    expect(t.takeException(), isNull);
  }, skip: !_shots);

  testWidgets('delete dialog', (t) async {
    _phone(t);
    await _pump(t, _opener(confirmDeleteAll));
    await t.tap(find.text('open'));
    await _save(t, 'delete_dialog');
  }, skip: !_shots);

  testWidgets('credits sheet', (t) async {
    _phone(t);
    await _pump(t, _opener(showCreditsSheet));
    await t.tap(find.text('open'));
    await _save(t, 'credits_sheet');
  }, skip: !_shots);

  testWidgets('settings 200% text 360x640', (t) async {
    _phone(t, small: true);
    await _pump(t, _settings(), scale: 2);
    await _save(t, 'settings_200pct');
  }, skip: !_shots);
}
