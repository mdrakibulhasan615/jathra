// T-021 off-device screenshots. Skipped in the normal run.
// Run: flutter test test/app/t021_shots_test.dart --dart-define=SHOTS=true
// Output: .shots/t21_*.png (Outfit and Phosphor Light from fonts/, via loadAppFont).
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart' show ByteData, FontLoader;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/app/share/share_card.dart';
import 'package:summit_tracker/app/share/share_page.dart';
import 'package:summit_tracker/app/stats/stats_tab_view.dart';
import 'package:summit_tracker/data/place_status.dart';
import 'package:summit_tracker/data/world_shapes.dart';

import 'helpers.dart';

const _shots = bool.fromEnvironment('SHOTS');
final _key = GlobalKey();

Future<void> _font(String family, List<String> paths) async {
  final f = FontLoader(family);
  for (final p in paths) {
    f.addFont(Future.value(ByteData.sublistView(File(p).readAsBytesSync())));
  }
  await f.load();
}

/// NE 50m in 0.1 degree ints, every 3rd point (a stand-in for the Builder's asset).
WorldShapes _ne50m() {
  final fc = jsonDecode(File('assets/m0/ne_50m_admin_0_countries.geojson').readAsStringSync()) as Map;
  final out = <String, List<Int32List>>{};
  for (final f in (fc['features'] as List).cast<Map>()) {
    final id = (f['properties'] as Map)['ADM0_A3'] as String;
    if (id == 'ATA') continue;
    final g = f['geometry'] as Map;
    final polys = g['type'] == 'Polygon' ? [g['coordinates']] : g['coordinates'] as List;
    for (final poly in polys.cast<List>()) {
      for (final ring in poly.cast<List>()) {
        final pts = <int>[];
        for (var i = 0; i < ring.length; i += 3) {
          final p = ring[i] as List;
          pts..add(((p[0] as num) * 10).round())..add(((p[1] as num) * 10).round());
        }
        if (pts.length >= 6) (out[id] ??= []).add(Int32List.fromList(pts));
      }
    }
  }
  return out;
}

const _statuses = {
  'MYS': PlaceStatus.lived, 'GBR': PlaceStatus.lived,
  'JPN': PlaceStatus.been, 'THA': PlaceStatus.been, 'IDN': PlaceStatus.been, 'FRA': PlaceStatus.been,
  'ITA': PlaceStatus.been, 'ESP': PlaceStatus.been, 'USA': PlaceStatus.been, 'AUS': PlaceStatus.been,
  'VNM': PlaceStatus.been, 'MAR': PlaceStatus.been,
  'BRA': PlaceStatus.wishlist, 'PER': PlaceStatus.wishlist, 'NZL': PlaceStatus.wishlist,
  'ISL': PlaceStatus.wishlist, 'NOR': PlaceStatus.wishlist, 'CAN': PlaceStatus.wishlist,
};

/// Phone 412x915 at DPR 2.6, or 360x640 at DPR 2 for the 200% text image.
void _phone(WidgetTester t, {bool small = false}) {
  t.view.devicePixelRatio = small ? 2 : 2.6;
  t.view.physicalSize = small ? const Size(720, 1280) : const Size(1071.2, 2379);
  addTearDown(t.view.reset);
  t.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

Future<void> _shot(WidgetTester t, Widget home, String name,
    {double scale = 1, bool small = false}) async {
  _phone(t, small: small);
  await t.pumpWidget(RepaintBoundary(key: _key, child: app(home, scale: scale)));
  await t.pump();
  await t.pump(const Duration(milliseconds: 400));
  expect(t.takeException(), isNull);
  final b = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await b.toImage(pixelRatio: t.view.devicePixelRatio);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('.shots/t21_$name.png')
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  });
}

void main() {
  late WorldShapes world;
  setUpAll(() async {
    if (!_shots) return;
    await loadAppFont();
    WidgetsApp.debugAllowBannerOverride = false;
    final root = Platform.environment['FLUTTER_ROOT'] ?? 'C:/dev/flutter';
    await _font('MaterialIcons', ['$root/bin/cache/artifacts/material_fonts/materialicons-regular.otf']);
    world = _ne50m();
  });

  ShareCard card() => ShareCard(shapes: world, statuses: _statuses, text: sampleText);
  const picked = {'EGY', 'KEN', 'IDN', 'THA'};

  testWidgets('quick pick', (t) => _shot(t, quickPick(picked: picked), 'quick_pick'), skip: !_shots);
  testWidgets('quick pick 200%', (t) => _shot(t, quickPick(picked: picked), 'quick_pick_200pct', scale: 2, small: true),
      skip: !_shots);
  testWidgets('banner', (t) => _shot(t, mapWithBanner(() {}), 'banner'), skip: !_shots);
  testWidgets('banner 200%', (t) => _shot(t, mapWithBanner(() {}), 'banner_200pct', scale: 2, small: true),
      skip: !_shots);
  testWidgets('share page', (t) => _shot(t, ShareView(captureKey: GlobalKey(), card: card(), onShare: () {}), 'share'),
      skip: !_shots);
  testWidgets('share loading', (t) => _shot(t, ShareView(captureKey: GlobalKey(), card: null, onShare: null), 'share_loading'),
      skip: !_shots);

  testWidgets('share card 1080 px', (t) async {
    _phone(t);
    final k = GlobalKey();
    await t.pumpWidget(app(Center(child: RepaintBoundary(key: k, child: card()))));
    await t.pump();
    final b = k.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    await t.runAsync(() async {
      final img = await b.toImage(pixelRatio: 1080 / ShareCard.size.width);
      expect(img.width, 1080);
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      File('.shots/t21_share_card_1080.png').writeAsBytesSync(png!.buffer.asUint8List());
    });
  }, skip: !_shots);

  testWidgets('stats with share', (t) => _shot(
      t,
      StatsTabView(countries: '12 of 197', percent: '6%', continents: '4 of 6', includeTerritories: false, onShare: () {}),
      'stats_share'), skip: !_shots);
}
