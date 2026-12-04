// T-026: glass share card. Legend icons, all keys hidden, opaque corners, small-country dot.
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/app/map/status_colors.dart' show Status;
import 'package:summit_tracker/app/share/share_card.dart';
import 'package:summit_tracker/app/share/share_flow.dart';
import 'package:summit_tracker/data/place_status.dart';
import 'package:summit_tracker/data/stats.dart' show StatsText;
import 'package:summit_tracker/data/world_shapes.dart';
import 'package:summit_tracker/design/design.dart';

import 'helpers.dart' show sampleText;

Int32List _box(int x0, int y0, int x1, int y1) => Int32List.fromList([x0, y0, x1, y0, x1, y1, x0, y1]);

final WorldShapes _shapes = {'AAA': [_box(-1200, 500, -700, 200)]};

Future<GlobalKey> _pump(WidgetTester t, Set<Status> shown) async {
  final key = GlobalKey();
  await t.pumpWidget(MaterialApp(
    home: Center(
      child: RepaintBoundary(
        key: key,
        child: ShareCard(shapes: _shapes, statuses: const {'AAA': PlaceStatus.been}, shown: shown, text: sampleText),
      ),
    ),
  ));
  expect(t.takeException(), isNull);
  return key;
}

Finder _inCard(Finder f) => find.descendant(of: find.byType(ShareCard), matching: f);

void main() {
  const icons = {Status.been: Ph.checkCircle, Status.lived: Ph.house, Status.wishlist: Ph.star};
  const labels = {Status.been: 'Been', Status.lived: 'Lived', Status.wishlist: 'Wishlist'};

  for (final shown in [
    {Status.been, Status.lived, Status.wishlist},
    {Status.been, Status.lived},
    {Status.wishlist},
  ]) {
    testWidgets('each shown key has its icon and label: $shown', (t) async {
      await _pump(t, shown);
      for (final s in Status.values.where(icons.containsKey)) {
        final want = shown.contains(s) ? findsOneWidget : findsNothing;
        expect(_inCard(find.byIcon(icons[s]!)), want, reason: '$s icon');
        expect(_inCard(find.text(labels[s]!)), want, reason: '$s label');
      }
    });
  }

  testWidgets('all keys hidden: no keys, the card still captures 1080 x 1350', (t) async {
    final key = await _pump(t, {});
    for (final s in icons.keys) {
      expect(_inCard(find.byIcon(icons[s]!)), findsNothing);
      expect(_inCard(find.text(labels[s]!)), findsNothing);
    }
    final png = (await t.runAsync(() => captureCard(key)))!;
    expect(ByteData.sublistView(png).getUint32(16), 1080);
    expect(ByteData.sublistView(png).getUint32(20), 1350);
  });

  testWidgets('PNG corners are opaque card background', (t) async {
    final key = await _pump(t, {Status.been});
    final b = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final px = (await t.runAsync(() async {
      final img = await b.toImage(pixelRatio: 3);
      final data = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
      final w = img.width, h = img.height;
      img.dispose();
      final bytes = data!.buffer.asUint8List();
      return [for (final (x, y) in [(0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)]) bytes.sublist((y * w + x) * 4, (y * w + x) * 4 + 4)];
    }))!;
    for (final p in px) {
      expect(p, [(Palette.bg.r * 255).round(), (Palette.bg.g * 255).round(), (Palette.bg.b * 255).round(), 255]);
    }
  });

  test('a small marked country gets a status dot; an unmarked one does not', () async {
    // 2 x 2 degrees at lon 0..2, lat 0..2: screen box (180..182, 82..84) on a 360 x 140 map.
    final shapes = {'SML': [_box(0, 0, 20, 20)]};
    Future<List<int>> pixel(Map<String, PlaceStatus> statuses) async {
      final rec = ui.PictureRecorder();
      WorldPainter(shapes: shapes, statuses: statuses).paint(Canvas(rec), const Size(360, 140));
      final img = await rec.endRecording().toImage(360, 140);
      final data = (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!.buffer.asUint8List();
      img.dispose();
      const i = (83 * 360 + 182) * 4; // 1.5 dp right of the centre: outside the box, inside the dot
      return data.sublist(i, i + 3);
    }

    int c(double v) => (v * 255).round();
    expect(await pixel({'SML': PlaceStatus.lived}), [c(Palette.lived.r), c(Palette.lived.g), c(Palette.lived.b)]);
    expect(await pixel({}), isNot([c(Palette.lived.r), c(Palette.lived.g), c(Palette.lived.b)]));
  });

  test('a marked country with an empty shape gets a dot at its centre', () async {
    // Centre lon 0, lat 0: screen (180, 84) on a 360 x 140 map.
    final shapes = <String, List<Int32List>>{'EMP': []};
    const centers = {'EMP': (lon: 0.0, lat: 0.0, zoom: 4.0)};
    Future<List<int>> pixel(Map<String, PlaceStatus> statuses) async {
      final rec = ui.PictureRecorder();
      WorldPainter(shapes: shapes, statuses: statuses, centers: centers).paint(Canvas(rec), const Size(360, 140));
      final img = await rec.endRecording().toImage(360, 140);
      final data = (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!.buffer.asUint8List();
      img.dispose();
      const i = (84 * 360 + 181) * 4;
      return data.sublist(i, i + 3);
    }

    int c(double v) => (v * 255).round();
    final been = [c(Palette.been.r), c(Palette.been.g), c(Palette.been.b)];
    expect(await pixel({'EMP': PlaceStatus.been}), been);
    expect(await pixel({}), isNot(been));
  });

  // Tester edge cases (T-026).
  testWidgets('zero marks: the card shows 0 values and captures 1080 x 1350', (t) async {
    final key = GlobalKey();
    await t.pumpWidget(MaterialApp(
      home: Center(
        child: RepaintBoundary(
          key: key,
          child: ShareCard(
            shapes: _shapes,
            statuses: const {},
            shown: const {Status.been, Status.lived},
            text: const StatsText(countries: '0 of 197', percent: '0%', continents: '0 of 6'),
          ),
        ),
      ),
    ));
    expect(t.takeException(), isNull);
    expect(_inCard(find.textContaining('0')), findsWidgets);
    final png = (await t.runAsync(() => captureCard(key)))!;
    expect(ByteData.sublistView(png).getUint32(16), 1080);
    expect(ByteData.sublistView(png).getUint32(20), 1350);
  });

  test('a marked country with no shape and no centre: no crash, no dot', () async {
    Future<List<int>> image(Map<String, PlaceStatus> statuses) async {
      final rec = ui.PictureRecorder();
      WorldPainter(shapes: _shapes, statuses: statuses).paint(Canvas(rec), const Size(360, 140));
      final img = await rec.endRecording().toImage(360, 140);
      final data = (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!.buffer.asUint8List();
      img.dispose();
      return data;
    }

    // 'NOS' is not in the shapes and has no centre; 'EMP' has an empty shape and no centre.
    final bare = await image({});
    expect(await image({'NOS': PlaceStatus.been}), bare);
    final withEmpty = <String, List<Int32List>>{..._shapes, 'EMP': []};
    final rec = ui.PictureRecorder();
    WorldPainter(shapes: withEmpty, statuses: const {'EMP': PlaceStatus.lived}).paint(Canvas(rec), const Size(360, 140));
    final img = await rec.endRecording().toImage(360, 140);
    final data = (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!.buffer.asUint8List();
    img.dispose();
    expect(data, bare);
  });
}
