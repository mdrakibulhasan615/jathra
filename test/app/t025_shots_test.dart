// T-025 off-device screenshots (frosted fallback: flutter test has no shader filters).
// Run: flutter test test/app/t025_shots_test.dart --dart-define=SHOTS=true
// Output: .shots/t25_*.png (S24+ size, 360 x 800 dp at DPR 2.6 is close to 412 x 915).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/app/backup/backup_banner.dart';
import 'package:summit_tracker/app/bootstrap_error_view.dart';
import 'package:summit_tracker/app/map/country_sheet.dart';
import 'package:summit_tracker/app/map/map_session.dart' show MapLook;
import 'package:summit_tracker/app/map/map_tab_view.dart';
import 'package:summit_tracker/app/search/country_search_page.dart';
import 'package:summit_tracker/app/settings/settings_tab_view.dart';
import 'package:summit_tracker/app/share/share_page.dart';
import 'package:summit_tracker/app/shell.dart';
import 'package:summit_tracker/app/stats/stats_tab_view.dart';
import 'package:summit_tracker/data/place_status.dart';
import 'package:summit_tracker/design/design.dart';

import 'helpers.dart';

const _shots = bool.fromEnvironment('SHOTS');
final _key = GlobalKey();

/// Dark map stand-in with land blocks, three marked "countries" and white "labels" (to judge text over the map).
class _FakeMap extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    c.drawRect(Offset.zero & s, Paint()..color = Palette.mapWater);
    final land = Paint()..color = Palette.mapLand;
    for (var i = 0; i < 14; i++) {
      final x = (i * 97 % 360).toDouble(), y = (i * 173 % 900).toDouble();
      c.drawRRect(RRect.fromLTRBR(x, y, x + 140, y + 110, const Radius.circular(30)), land);
    }
    final marks = [Palette.been, Palette.lived, Palette.wishlist];
    for (var i = 0; i < 3; i++) {
      c.drawCircle(Offset(80.0 + i * 100, 220.0 + i * 120), 40, Paint()..color = marks[i].withValues(alpha: MapFill.tintLow));
    }
    final label = Paint()..color = const Color(0xCCFFFFFF);
    for (var i = 0; i < 8; i++) {
      c.drawRect(Rect.fromLTWH((i * 131 % 300).toDouble(), 60.0 + i * 95, 70, 6), label);
    }
  }

  @override
  bool shouldRepaint(_FakeMap old) => false;
}

Widget _shell({int tab = 0, Widget? banner}) => Shell(
  initialIndex: tab,
  mapTab: MapTabView(
    mapSlot: CustomPaint(painter: _FakeMap()),
    look: ValueNotifier(MapLook.flat),
    onMapChoice: () {},
    onSearch: () {},
    onZoomIn: () {},
    onZoomOut: () {},
    banner: banner,
  ),
  mountainsTab: const SizedBox(),
  statsTab: StatsTabView(countries: '12 of 197', percent: '6.1%', continents: '3 of 6', includeTerritories: false, onShare: () {}),
  settingsTab: SettingsTabView(includeTerritories: true, onIncludeTerritories: (_) {}, onBulkAdd: () {}, onCredits: () {}, onDeleteAll: () {}),
);

Future<void> _shot(WidgetTester t, String name, Widget home, {double scale = 1, Future<void> Function(BuildContext c)? then}) async {
  t.view.devicePixelRatio = 2.6;
  t.view.physicalSize = const Size(1071.2, 2379);
  addTearDown(t.view.reset);
  await t.pumpWidget(RepaintBoundary(
    key: _key,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      // Above the Navigator: sheets and dialogs get the same text scale and insets.
      builder: (c, w) => MediaQuery(
        data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale), padding: const EdgeInsets.only(top: 40, bottom: 24)),
        child: w!,
      ),
      home: home,
    ),
  ));
  await t.pumpAndSettle();
  if (then != null) {
    await then(t.element(find.byWidget(home)));
    await t.pumpAndSettle();
  }
  expect(t.takeException(), isNull);
  final b = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await b.toImage(pixelRatio: t.view.devicePixelRatio);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('.shots/t25_$name.png')
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  });
}

Future<void> _sheet(BuildContext c) async {
  // Not awaited: the sheet stays open for the shot.
  showCountrySheet(c, iso3: 'MYS', name: 'Malaysia', status: PlaceStatus.lived, year: 2019, visits: 3, notes: 'Penang in May.',
      onStatus: (_) {}, onClear: () {}, onDetails: ({year, visits, notes}) {});
}

void main() {
  setUpAll(loadAppFont);
  final skip = !_shots;

  testWidgets('shots: country sheet', (t) => _shot(t, 'sheet', _shell(), then: _sheet), skip: skip);
  testWidgets('shots: country sheet 200%', (t) => _shot(t, 'sheet_200', _shell(), scale: 2, then: _sheet), skip: skip);
  testWidgets('shots: stats', (t) => _shot(t, 'stats', _shell(tab: 2)), skip: skip);
  testWidgets('shots: stats 200%', (t) => _shot(t, 'stats_200', _shell(tab: 2), scale: 2), skip: skip);
  testWidgets('shots: settings', (t) => _shot(t, 'settings', _shell(tab: 3)), skip: skip);
  testWidgets('shots: settings 200%', (t) => _shot(t, 'settings_200', _shell(tab: 3), scale: 2), skip: skip);
  testWidgets('shots: delete dialog', (t) => _shot(t, 'dialog', _shell(tab: 3), then: (c) async {
    confirmDeleteAll(c); // not awaited: the dialog stays open for the shot
  }), skip: skip);
  testWidgets('shots: banner on the map', (t) => _shot(t, 'banner', _shell(banner: BackupBanner(entries: 10, onNotNow: () {}))), skip: skip);
  testWidgets('shots: banner 200%', (t) => _shot(t, 'banner_200', _shell(banner: BackupBanner(entries: 10, onNotNow: () {})), scale: 2), skip: skip);
  testWidgets('shots: quick pick', (t) => _shot(t, 'quick_pick', quickPick(picked: {'EGY', 'KEN'})), skip: skip);
  testWidgets('shots: quick pick 200%', (t) => _shot(t, 'quick_pick_200', quickPick(picked: {'EGY'}), scale: 2), skip: skip);
  testWidgets('shots: search', (t) => _shot(t, 'search', CountrySearchPage(search: fakeSearch)), skip: skip);
  for (final (name, q) in [('search_mal', 'Mal'), ('search_none', 'Atlantis')]) {
    testWidgets('shots: $name', (t) => _shot(t, name, CountrySearchPage(search: fakeSearch), then: (_) => t.enterText(find.byType(TextField), q)), skip: skip);
  }
  // Error state: the loading spinner never settles in pumpAndSettle.
  testWidgets('shots: share error', (t) => _shot(t, 'share_error', ShareView(captureKey: GlobalKey(), card: null, error: 'Map not ready. Try again later.', onShare: () {})), skip: skip);
  testWidgets('shots: bootstrap error', (t) => _shot(t, 'bootstrap_error', BootstrapErrorView(onRetry: () {})), skip: skip);
  testWidgets('shots: snack', (t) => _shot(t, 'snack', _shell(tab: 3), then: (c) async {
    ScaffoldMessenger.of(c).showSnackBar(const SnackBar(content: Text('All marks deleted.')));
  }), skip: skip);
}
