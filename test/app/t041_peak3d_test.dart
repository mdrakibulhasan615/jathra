// T-041 3D hero: mesh math and draw order, bad input, bundled assets, and the hero on the mountain page.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/app/mountains/mountain_page_view.dart';
import 'package:summit_tracker/app/mountains/peak3d.dart';
import 'package:summit_tracker/app/settings/credits_sheet.dart';
import 'package:summit_tracker/data/data.dart';
import 'package:summit_tracker/design/design.dart';

import 'helpers.dart';

const _n = 16;

Peak3dGeometry _geometry() {
  final heights = Uint16List(_n * _n)..fillRange(0, _n * _n, 1000);
  heights[(_n ~/ 2) * _n + _n ~/ 2] = 3000;
  return Peak3dGeometry.parse(heights.buffer.asUint8List(), jsonEncode({'grid': _n, 'sizeKm': 7, 'base': 1000}));
}

const _label = '3D model of Kinabalu. Drag sideways to turn.';

MountainPageView _page(Widget hero) => MountainPageView(
      data: const MountainPageData(
        peak: Peak(id: 'peak:Q60967', name: 'Kinabalu', height: 4095, lat: 6.07, lon: 116.55),
        countries: [],
        jathraRank: 1,
        jathraTotal: 2,
      ),
      onToggleWishlist: () {},
      onSaveClimb: (_, _) async {},
      onDeleteClimb: (_) async {},
      hero: hero,
    );

void main() {
  setUpAll(loadAppFont);

  test('mesh: true scale in km, north is -z, edges transparent and centre opaque, all white', () {
    final g = _geometry();
    expect(g.peakY, 2.0);
    expect([g.xyz[0], g.xyz[2]], [-3.5, -3.5]);
    expect(g.colors.first, 0x00FFFFFF);
    expect(g.colors[(_n ~/ 2) * _n + _n ~/ 2], -1);
  });

  test('projection: yaw turns about the vertical axis like the prototype (east goes to the back at +90)', () {
    final g = _geometry();
    final out = Float32List(_n * _n * 2);
    const mid = _n ~/ 2;
    double y(int row, int col) => out[(row * _n + col) * 2 + 1];
    g.project(0, 400, 300, out);
    expect(y(0, mid), lessThan(y(_n - 1, mid))); // north is at the back (higher on screen)
    g.project(math.pi / 2, 400, 300, out);
    expect(y(mid, _n - 1), lessThan(y(mid, 0))); // east is at the back
  });

  test('draw order: far to near for every yaw, also negative and over one turn', () {
    final g = _geometry();
    for (var deg = -355; deg <= 720; deg += 10) {
      final yaw = deg * math.pi / 180;
      final order = g.orderFor(yaw);
      expect(order.length % 3, 0);
      double depth(int i) => g.xyz[i * 3 + 2] * math.cos(yaw) - g.xyz[i * 3] * math.sin(yaw); // larger = nearer
      expect(depth(order.first), lessThan(depth(order.last)), reason: 'yaw $deg');
    }
  });

  test('bad input throws FormatException', () {
    final ok = jsonEncode({'grid': 4, 'sizeKm': 7, 'base': 0});
    expect(() => Peak3dGeometry.parse(Uint8List(31), ok), throwsFormatException);
    for (final meta in ['[]', '{}', 'not json', '{"grid":1000,"sizeKm":7,"base":0}', '{"grid":4,"sizeKm":-1,"base":0}']) {
      expect(() => Peak3dGeometry.parse(Uint8List(32), meta), throwsFormatException, reason: meta);
    }
  });

  test('markers: same camera as the mesh, hidden behind a ridge, shown from the other side', () {
    // A north-south ridge through the middle; one point just west of it.
    final heights = Uint16List(64 * 64)..fillRange(0, 64 * 64, 1000);
    for (var row = 0; row < 64; row++) {
      heights[row * 64 + 32] = 3000;
    }
    final g = Peak3dGeometry.parse(
        heights.buffer.asUint8List(),
        jsonEncode({
          'grid': 64,
          'sizeKm': 8,
          'base': 1000,
          'markers': [{'name': 'A', 'tag': 'A', 'm': 1000, 'u': -0.15, 'v': 0}],
          'route': [[-0.15, 0], [0.3, 0]],
        }));
    final (x, y, z) = g.pointAt(g.markers.single.u, g.markers.single.v);
    expect([x, z], [closeTo(-0.6, 1e-9), 0]);
    expect(g.hidden(g.eyeAt(math.pi / 2, 400, 300), x, y, z), isFalse); // eye in the west
    expect(g.hidden(g.eyeAt(-math.pi / 2, 400, 300), x, y, z), isTrue); // eye in the east, behind the ridge
    expect(g.heightAt(0.3, 0), 0);
    expect(g.route[1], closeTo(0.04, 1e-6)); // draped: lifted above the flat ground
    expect(g.route.reduce(math.max), greaterThan(1)); // and over the ridge
    expect(() => Peak3dGeometry.parse(Uint8List(32), '{"grid":4,"sizeKm":7,"base":0,"markers":[{"name":"A","tag":"A","m":1,"u":2,"v":0}]}'),
        throwsFormatException);
  });

  double gap(Rect r, Offset p) => (Offset(p.dx.clamp(r.left, r.right), p.dy.clamp(r.top, r.bottom)) - p).distance;

  test('Everest labels at every yaw: own dot is the nearest, no overlaps, few dropped', () {
    final g = Peak3dGeometry.parse(
        File('assets/peaks3d/Q513.bin').readAsBytesSync(), File('assets/peaks3d/Q513.json').readAsStringSync());
    // About the real tag boxes at 12 px (text scale 1.3 for the last view), in the painter's order (summit, base camp, then from the top down).
    final m = g.markers;
    final ranked = [m.last, m.first, ...m.sublist(1, m.length - 1).reversed];
    final sizes = [for (final r in ranked) Size(r.tag == 'Summit' ? 52 : 24, 19)];
    var wanted = 0, placed = 0;
    // The model area is the 4:3 hero less the legend.
    for (final view in const [Size(328, 210), Size(360, 232), Size(400, 262), Size(320, 176)]) {
      for (var deg = 0; deg < 360; deg++) {
        final (dots, hidden) = g.dotsAt(deg * math.pi / 180, view.width, view.height, ranked);
        final scale = view.width == 320 ? 1.3 : 1.0;
        final boxes = placeLabels(
            dots, [for (final h in hidden) !h], [for (final s in sizes) s * scale], (Offset.zero & view).deflate(2), const []);
        for (var i = 0; i < boxes.length; i++) {
          if (!hidden[i]) wanted++;
          final b = boxes[i];
          if (b == null) continue;
          placed++;
          expect(hidden[i], isFalse);
          for (var j = 0; j < dots.length; j++) {
            if (j != i) {
              expect(gap(b, dots[j]), greaterThan(gap(b, dots[i])), reason: '${ranked[i].name} at $deg, $view');
              if (boxes[j] != null) expect(b.overlaps(boxes[j]!), isFalse);
            }
          }
        }
      }
    }
    // The start view labels every dot.
    final (dots, hidden) = g.dotsAt(peak3dIds['peak:Q513']! * math.pi / 180, 360, 232, ranked);
    expect(hidden, everyElement(isFalse));
    expect(placeLabels(dots, [for (final h in hidden) !h], sizes, (Offset.zero & const Size(360, 232)).deflate(2), const []),
        everyElement(isNotNull));
    printOnFailure('placed $placed of $wanted');
    // ignore: avoid_print
    print('labels placed: $placed of $wanted visible dots');
    // Dropped tags are dots that almost coincide at that yaw; the legend still lists them.
    expect(placed / wanted, greaterThan(0.9));
  });

  testWidgets('bundled assets of both peaks load and fit the size target', (t) async {
    for (final id in peak3dIds.keys) {
      await t.runAsync(() async {
        final m = await loadPeak3d(id);
        final everest = id == 'peak:Q513';
        expect(m.geometry.n, everest ? 192 : 128);
        expect([m.image.width, m.image.height], everest ? [1024, 1024] : [512, 512]);
        expect(m.geometry.markers.map((e) => e.name), everest
            ? ['Base Camp', 'Camp 1', 'Camp 2', 'Camp 3', 'South Col', 'Summit']
            : isEmpty);
        // Every camp sits on the model within 200 m of its altitude.
        final base = (jsonDecode(await rootBundle.loadString('assets/peaks3d/${id.substring(5)}.json')) as Map)['base'] as int;
        for (final c in m.geometry.markers) {
          expect(base + m.geometry.heightAt(c.u, c.v) * 1000, closeTo(c.metres, 200), reason: c.name);
        }
        expect(m.geometry.peakY, greaterThan(2));
        m.image.dispose();
        final stem = 'assets/peaks3d/${id.substring(5)}';
        final bytes = (await rootBundle.load('$stem.bin')).lengthInBytes + (await rootBundle.load('$stem.webp')).lengthInBytes;
        expect(bytes, lessThanOrEqualTo((everest ? 250 : 100) * 1024));
      });
    }
  });

  Future<ui.Image> pumpHero(WidgetTester t) async {
    final image = (await t.runAsync(() => createTestImage(width: 8, height: 8, cache: false)))!;
    await t.pumpWidget(MaterialApp(
      theme: buildTheme(),
      home: _page(Peak3dView(peakId: 'peak:Q60967', name: 'Kinabalu', loader: (_) async => Peak3dModel(_geometry(), image))),
    ));
    await t.pumpAndSettle();
    return image;
  }

  double hintOpacity(WidgetTester t) =>
      t.widget<AnimatedOpacity>(find.ancestor(of: find.text('Drag to turn'), matching: find.byType(AnimatedOpacity))).opacity;

  testWidgets('hero: model, captions, label; link opens credits; no placeholder', (t) async {
    final handle = t.ensureSemantics();
    await pumpHero(t);
    expect(find.bySemanticsLabel(_label), findsOneWidget);
    expect(find.byType(HeroPlaceholder), findsNothing);
    expect(hintOpacity(t), 1);
    await t.tap(find.text('Terrain data'));
    await t.pumpAndSettle();
    expect(find.byType(CreditsSheetView), findsOneWidget);
    expect(t.takeException(), isNull);
    handle.dispose();
  });

  testWidgets('sideways drag turns and hides the hint; vertical drag scrolls the page; dispose frees the image',
      (t) async {
    t.view.physicalSize = const Size(360, 500);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final image = await pumpHero(t);
    final hero = find.byType(Peak3dView);
    final top = t.getTopLeft(hero).dy;
    await t.drag(hero, const Offset(0, -80));
    await t.pumpAndSettle();
    expect(t.getTopLeft(hero).dy, lessThan(top));
    expect(hintOpacity(t), 1);
    await t.drag(hero, const Offset(120, 0));
    await t.pumpAndSettle();
    expect(hintOpacity(t), 0);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
    expect(image.debugDisposed, isTrue);
  });

  testWidgets('a11y: increase / decrease turn 45 deg, arrow keys 15 deg', (t) async {
    final handle = t.ensureSemantics();
    await pumpHero(t);
    final paint = find.descendant(of: find.byType(Peak3dView), matching: find.byType(CustomPaint)).last;
    double deg() => ((t.widget<CustomPaint>(paint).painter! as dynamic).yaw.value as double) * 180 / math.pi;
    final node = t.getSemantics(find.bySemanticsLabel(_label));
    void act(SemanticsAction a) => t.binding.renderViews.single.owner!.semanticsOwner!.performAction(node.id, a);
    expect(deg(), closeTo(150, 1e-9));
    act(SemanticsAction.increase);
    expect(deg(), closeTo(195, 1e-9));
    act(SemanticsAction.decrease);
    expect(deg(), closeTo(150, 1e-9));
    Focus.of(t.element(paint)).requestFocus();
    await t.pump();
    await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    expect(deg(), closeTo(165, 1e-9));
    await t.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    expect(deg(), closeTo(150, 1e-9));
    handle.dispose();
  });

  testWidgets('load error: glass placeholder, no captions', (t) async {
    await t.pumpWidget(MaterialApp(
      theme: buildTheme(),
      home: _page(Peak3dView(peakId: 'peak:Q60967', name: 'Kinabalu', loader: (_) async => throw const FormatException('x'))),
    ));
    await t.pumpAndSettle();
    expect(find.byType(HeroPlaceholder), findsOneWidget);
    expect(find.text('Terrain data'), findsNothing);
    expect(find.text('Drag to turn'), findsNothing);
  });

  testWidgets('page closed before the load ends: the late image is disposed', (t) async {
    final image = (await t.runAsync(() => createTestImage(width: 8, height: 8, cache: false)))!;
    final done = Completer<Peak3dModel>();
    await t.pumpWidget(MaterialApp(home: Peak3dView(peakId: 'peak:Q513', name: 'Everest', loader: (_) => done.future)));
    await t.pumpWidget(const SizedBox());
    done.complete(Peak3dModel(_geometry(), image));
    await t.pump();
    expect(image.debugDisposed, isTrue);
  });
}
