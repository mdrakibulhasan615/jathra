// T-021 Tester additions: Stats tab share wiring, and a share card shot from the real asset.
// Shot run: flutter test test/app/t021_extra_test.dart --dart-define=SHOTS=true
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart' show FontLoader;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/app/quick_pick/quick_pick_screen.dart';
import 'package:summit_tracker/app/settings/settings_service.dart';
import 'package:summit_tracker/app/share/share_card.dart';
import 'package:summit_tracker/app/share/share_flow.dart';
import 'package:summit_tracker/app/stats/stats_tab.dart';
import 'package:summit_tracker/app/shell.dart';
import 'package:summit_tracker/data/data.dart';
import 'package:summit_tracker/main.dart';

import '../data/data_helpers.dart';
import 't020_logic_test.dart' show closeDb, host, services, settle;
import 't020_views_test.dart' show app;
import 't021_views_test.dart' show sampleText;

const _shots = bool.fromEnvironment('SHOTS');

void main() {
  for (final done in [false, true]) {
    testWidgets('MainApp reads the quick pick flag: $done -> ${done ? 'shell' : 'quick pick'}', (t) async {
      final db = await memDb(countries: fullFixture());
      if (done) await SettingsService(db).setQuickPickDone(true);
      await t.pumpWidget(MainApp(boot: () async => services(db, DriftPlacesRepository(db))));
      await settle(t);
      expect(find.byType(QuickPickScreen), done ? findsNothing : findsOneWidget);
      expect(find.byType(Shell), done ? findsOneWidget : findsNothing);
      await t.pumpWidget(const SizedBox()); // MainApp.dispose closes the DB.
      await settle(t);
    });
  }

  testWidgets('Stats tab: Share my map pushes one SharePage on a double tap', (t) async {
    final db = await memDb(countries: fullFixture());
    await t.pumpWidget(host(services(db, DriftPlacesRepository(db)), const StatsTab()));
    await settle(t);
    final button = find.text('Share my map');
    expect(button, findsOneWidget);
    await t.tap(button);
    await t.tap(button, warnIfMissed: false);
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    expect(find.byType(SharePage), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await closeDb(t, db);
  });

  // Real asset: Russia and Fiji cross the antimeridian; Lived = hatch, Wishlist = dots.
  testWidgets('share card from world_simple.v1.json (real asset shot)', (t) async {
    final f = FontLoader('Inter');
    for (final n in ['Regular', 'Medium', 'SemiBold']) {
      f.addFont(Future.value(ByteData.sublistView(File('fonts/Inter-$n.ttf').readAsBytesSync())));
    }
    await f.load();
    final root = Platform.environment['FLUTTER_ROOT'] ?? 'C:/dev/flutter';
    final icons = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.sublistView(
          File('$root/bin/cache/artifacts/material_fonts/materialicons-regular.otf').readAsBytesSync())));
    await icons.load();

    final shapes = parseWorldShapes(File('assets/geo/world_simple.v1.json').readAsStringSync());
    const statuses = {
      'RUS': PlaceStatus.been, 'FJI': PlaceStatus.been, 'USA': PlaceStatus.lived, 'ZAF': PlaceStatus.lived,
      'BRA': PlaceStatus.wishlist, 'AUS': PlaceStatus.wishlist, 'CAN': PlaceStatus.wishlist,
      'IDN': PlaceStatus.been, 'NZL': PlaceStatus.lived, 'LSO': PlaceStatus.been,
    };
    final k = GlobalKey();
    await t.pumpWidget(app(Center(child: RepaintBoundary(
      key: k, child: ShareCard(shapes: shapes, statuses: statuses, text: sampleText)))));
    await t.pump();
    expect(t.takeException(), isNull);
    final b = k.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    await t.runAsync(() async {
      final img = await b.toImage(pixelRatio: 1080 / ShareCard.size.width);
      expect(img.width, 1080);
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      img.dispose();
      File('.shots/t21_share_card_real.png')
        ..parent.createSync(recursive: true)
        ..writeAsBytesSync(png!.buffer.asUint8List());
    });
  }, skip: !_shots);
}
