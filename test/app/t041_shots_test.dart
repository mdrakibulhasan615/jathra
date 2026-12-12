// T-041 off-device screenshots of the 3D hero with the bundled models, at the start yaw and +90 / +180 deg.
// Run: flutter test test/app/t041_shots_test.dart --dart-define=SHOTS=true
// Output: .shots/t41_*.png (360 dp wide at DPR 2).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/app/mountains/mountain_page_view.dart';
import 'package:summit_tracker/app/mountains/peak3d.dart';
import 'package:summit_tracker/data/db/app_db.dart' show Peak;
import 'package:summit_tracker/design/design.dart';

import 'helpers.dart';

const _shots = bool.fromEnvironment('SHOTS');
final _key = GlobalKey();

void main() {
  setUpAll(loadAppFont);

  for (final id in peak3dIds.keys) {
    testWidgets('shots: $id', (t) async {
      t.view.devicePixelRatio = 2;
      t.view.physicalSize = const Size(720, 1100);
      addTearDown(t.view.reset);
      final model = (await t.runAsync(() => loadPeak3d(id)))!;
      await t.pumpWidget(RepaintBoundary(
        key: _key,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: buildTheme(),
          home: MountainPageView(
            data: MountainPageData(
              peak: Peak(id: id, name: id, height: 4095, lat: 0, lon: 0),
              countries: const [],
              jathraRank: 1,
              jathraTotal: 2,
            ),
            onToggleWishlist: () {},
            onSaveClimb: (_, _) async {},
            onDeleteClimb: (_) async {},
            hero: Peak3dView(peakId: id, name: id, loader: (_) async => model),
          ),
        ),
      ));
      await t.pumpAndSettle();
      final semantics = t.ensureSemantics();
      for (final turn in [0, 90, 180, 270]) {
        expect(t.takeException(), isNull);
        final b = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        await t.runAsync(() async {
          final img = await b.toImage(pixelRatio: 2);
          final png = await img.toByteData(format: ui.ImageByteFormat.png);
          File('.shots/t41_${id.substring(5)}_$turn.png')
            ..parent.createSync(recursive: true)
            ..writeAsBytesSync(png!.buffer.asUint8List());
        });
        // 90 deg at 0.008 rad per pixel; the first 20 px of a test drag are touch slop.
        await t.drag(find.byType(Peak3dView), const Offset(216.35, 0));
        await t.pumpAndSettle();
      }
      semantics.dispose();
    }, skip: !_shots);
  }
}
