// T-025 Phase 2: credits glass sheet, flat attribution, seamless hatch, no old tokens. T-029: no dot layer.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/app/map/hatch_tile.dart';
import 'package:summit_tracker/app/map/map_session.dart';
import 'package:summit_tracker/app/map/map_tab_view.dart';
import 'package:summit_tracker/app/settings/credits_sheet.dart';
import 'package:summit_tracker/design/design.dart';

import 'helpers.dart' show app, small;

void main() {
  testWidgets('credits: glass sheet with every credit line; a tap above closes it', (t) async {
    small(t);
    await t.pumpWidget(
      app(Align(
        alignment: Alignment.bottomCenter, // a tap above the sheet also reaches the page below (T-030)
        child: Builder(builder: (c) => TextButton(onPressed: () => showCreditsSheet(c), child: const Text('open'))),
      )),
    );
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    expect(find.byType(GlassSheet), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);
    for (final s in [
      'Credits and map info',
      'Country shapes: Natural Earth (public domain).',
      'NASA Earth Observatory',
      'Mapterhorn',
      'Copernicus GLO-30',
      '© DLR e.V. 2010-2014',
      '© Airbus Defence and Space GmbH 2014-2018',
      'European Union and ESA',
      'Malaysia districts',
      'Flat map: MapLibre, own style. Works offline.',
      'Green map: MapLibre with NASA imagery and relief. Works offline.',
      'Globe: Mapbox. Needs the internet.',
    ]) {
      expect(find.textContaining(s), findsWidgets, reason: s);
    }
    await t.tapAt(const Offset(180, 10));
    await t.pumpAndSettle();
    expect(find.byType(GlassSheet), findsNothing);
  });

  test('T-029: no map look adds the small-country dot layer', () {
    for (final f in ['country_layer', 'maplibre_probe', 'mapbox_probe']) {
      final src = File('lib/app/map/$f.dart').readAsStringSync();
      expect(src, isNot(contains('countries-dot')), reason: f); // T-039: peak pins legitimately use circle layers
    }
  });

  group('attribution strip', () {
    Future<void> pump(WidgetTester t, MapLook look, {bool chrome = true}) async {
      small(t);
      await t.pumpWidget(
        app(
          MapChrome(
            visible: chrome,
            child: Scaffold(
              body: MapTabView(
                mapSlot: const ColoredBox(color: Palette.mapLand),
                look: ValueNotifier(look),
                onMapChoice: () {},
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('flat: Natural Earth, same style as the green line', (t) async {
      await pump(t, MapLook.flat);
      final text = t.widget<Text>(find.text(MapTabView.flatAttribution));
      expect(text.textScaler, TextScaler.noScaling);
      expect(text.maxLines, 1);
      expect(text.style!.color, Palette.ink2);
      expect(text.style!.letterSpacing, 0);
      expect(find.bySemanticsLabel('Map data: Natural Earth'), findsOneWidget);
      expect(find.text(MapTabView.greenAttribution), findsNothing);
    });

    testWidgets('green: NASA line; globe: none (Mapbox draws its own)', (t) async {
      await pump(t, MapLook.green);
      expect(find.text(MapTabView.greenAttribution), findsOneWidget);
      expect(find.text(MapTabView.flatAttribution), findsNothing);
      await pump(t, MapLook.globe);
      expect(find.text(MapTabView.greenAttribution), findsNothing);
      expect(find.text(MapTabView.flatAttribution), findsNothing);
    });

    testWidgets('off the map tab: no attribution', (t) async {
      await pump(t, MapLook.flat, chrome: false);
      expect(find.text(MapTabView.flatAttribution), findsNothing);
    });
  });

  testWidgets('hatch tiles wrap: edge rows and columns carry the same ink as inside', (t) async {
    // Exact pixel compare is not possible: the test rasterizer differs by up to ~70 alpha in single
    // pixels for the same line at another length. The ink per row and column is stable (< 6 %).
    // The old tile (butt ends on the tile edge) lost 20-33 % on the top and bottom rows: the seam.
    Future<void> check(ui.Image img, String reason) async {
      final n = img.width;
      final d = (await img.toByteData())!;
      int a(int x, int y) => d.getUint8((y * n + x) * 4 + 3);
      final rows = [for (var y = 0; y < n; y++) [for (var x = 0; x < n; x++) a(x, y)].reduce((p, q) => p + q)];
      final cols = [for (var x = 0; x < n; x++) [for (var y = 0; y < n; y++) a(x, y)].reduce((p, q) => p + q)];
      final mean = rows.reduce((p, q) => p + q) / n;
      expect(mean, greaterThan(0), reason: reason);
      for (final (i, v) in [...rows, ...cols].indexed) {
        expect((v / mean - 1).abs(), lessThan(0.08), reason: '$reason ${i < n ? 'row $i' : 'column ${i - n}'}');
      }
      img.dispose();
    }

    await t.runAsync(() async {
      for (final px in [16, 32, 42, 45, 63, 72]) {
        await check(await buildPatternTile(StatusKind.lived, px), 'lived $px');
      }
      await check(await buildHatchTile(), 'area hatch');
    });
  });

  test('nothing uses the removed compatibility layer', () {
    final removed = RegExp(
      r"tokens/(colors|typography|spacing|motion)\.dart|\bAppColors\b|\bAppType\b|\bSpace\.|\bRadii\.|"
      r'Motion\.(fast|slow|enter|leave)\b|buildTheme\(Brightness',
    );
    for (final f in [...Directory('lib').listSync(recursive: true), ...Directory('test').listSync(recursive: true)]
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart') && !f.path.endsWith('t025_logic_test.dart'))) {
      expect(removed.hasMatch(f.readAsStringSync()), isFalse, reason: f.path);
    }
    for (final f in ['colors', 'typography', 'spacing', 'motion']) {
      expect(File('lib/design/tokens/$f.dart').existsSync(), isFalse, reason: f);
    }
  });
}
