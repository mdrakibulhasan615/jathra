// README screenshots: country sheet with the photo fan deck, filled with drawn dummy photos (no real photos, no account).
// Run: flutter test test/app/readme_shots_test.dart --dart-define=SHOTS=true
// Output: docs/screenshots/photos-*.png (360 x 800 dp at DPR 2.6).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/app/map/country_sheet.dart';
import 'package:summit_tracker/data/place_status.dart';
import 'package:summit_tracker/design/design.dart';
import 'package:summit_tracker/photos/photo_gallery.dart';

import 'fakes.dart';
import 'helpers.dart' show loadAppFont;

const _shots = bool.fromEnvironment('SHOTS');
final _key = GlobalKey();

/// Fake store whose thumbs come from a local test server.
class _ServedStore extends FakePhotoStore {
  _ServedStore(this.base);
  final String base;
  @override
  Future<Map<String, String>> signedUrls(List<String> paths, {Duration expiresIn = const Duration(hours: 1)}) async =>
      {for (final p in paths) p: '$base/$p'};
}

/// A simple drawn landscape: sky gradient, sun, two mountain layers, ground.
Future<List<int>> _dummy(List<Color> sky, Color far, Color near, Color sun) async {
  const w = 600.0, h = 800.0;
  final rec = ui.PictureRecorder();
  final c = Canvas(rec);
  c.drawRect(const Rect.fromLTWH(0, 0, w, h),
      Paint()..shader = ui.Gradient.linear(Offset.zero, const Offset(0, h), sky));
  c.drawCircle(const Offset(420, 250), 70, Paint()..color = sun);
  c.drawPath(Path()..moveTo(0, 520)..lineTo(170, 300)..lineTo(300, 430)..lineTo(450, 260)..lineTo(w, 470)..lineTo(w, h)..lineTo(0, h)..close(),
      Paint()..color = far);
  c.drawPath(Path()..moveTo(0, 640)..lineTo(220, 470)..lineTo(380, 600)..lineTo(w, 520)..lineTo(w, h)..lineTo(0, h)..close(),
      Paint()..color = near);
  final img = await rec.endRecording().toImage(w.toInt(), h.toInt());
  return (await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
}

Future<void> _save(WidgetTester t, String name) async {
  expect(t.takeException(), isNull);
  final b = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await b.toImage(pixelRatio: t.view.devicePixelRatio);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('docs/screenshots/photos-$name.png')
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  });
}

/// Lets real network loads and image decodes finish between frames.
Future<void> _settleImages(WidgetTester t) async {
  for (var i = 0; i < 10; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
    await t.pump(const Duration(milliseconds: 50));
  }
  await t.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFont);

  testWidgets('shots: country sheet with dummy photos', (t) async {
    HttpOverrides.global = null; // the test binding blocks real HTTP; the photos come from 127.0.0.1
    final server = (await t.runAsync(() => HttpServer.bind(InternetAddress.loopbackIPv4, 0)))!;
    addTearDown(() => server.close(force: true));
    final photos = (await t.runAsync(() async => [
      await _dummy([const Color(0xFF2B4C7E), const Color(0xFFF2A65A)], const Color(0xFF3E4A6B), const Color(0xFF1F2A44), const Color(0xFFFFE3B0)),
      await _dummy([const Color(0xFF7EC8E3), const Color(0xFFE8F4F8)], const Color(0xFF8FA9B8), const Color(0xFF4F6D7A), const Color(0xFFFFFFFF)),
      await _dummy([const Color(0xFF3A1C71), const Color(0xFFD76D77)], const Color(0xFF5B2A6E), const Color(0xFF2A1238), const Color(0xFFFFAF7B)),
    ]))!;
    server.listen((r) {
      final i = ['a', 'b', 'c'].indexWhere((id) => r.uri.path.contains('/${id}_t'));
      r.response.headers.contentType = ContentType('image', 'png');
      r.response.add(photos[i < 0 ? 0 : i]);
      r.response.close();
    });
    final store = _ServedStore('http://127.0.0.1:${server.port}')
      ..photos.addAll([for (final id in ['a', 'b', 'c']) FakePhotoStore.make(id, placeId: 'place:JPN')]);

    t.view.devicePixelRatio = 2.6;
    t.view.physicalSize = const Size(936, 2080); // 360 x 800 dp
    addTearDown(t.view.reset);
    await t.pumpWidget(RepaintBoundary(
      key: _key,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        builder: (c, w) => MediaQuery(data: MediaQuery.of(c).copyWith(padding: const EdgeInsets.only(top: 40, bottom: 24)), child: w!),
        home: const Scaffold(body: ColoredBox(color: Color(0xFF1B2733), child: SizedBox.expand())),
      ),
    ));
    final ctx = t.element(find.byType(Scaffold));
    showCountrySheet(
      ctx,
      iso3: 'JPN',
      name: 'Japan',
      status: PlaceStatus.been,
      year: 2024,
      visits: 2,
      notes: 'Cherry blossoms in Kyoto, ramen in Tokyo.',
      onStatus: (_) {},
      onClear: () {},
      onDetails: ({year, visits, notes}) {},
      photos: PhotoGallery(placeId: 'place:JPN', store: store, onAdd: (_) async => false),
    );
    await _settleImages(t);
    await t.drag(find.text('Notes'), const Offset(0, -500)); // scroll the sheet so the deck shows
    await _settleImages(t);
    if (_shots) await _save(t, 'collapsed');

    await t.tap(find.byKey(const Key('photo-a')));
    await _settleImages(t);
    if (_shots) await _save(t, 'expanded');

    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(hours: 2)); // flush the gallery's URL refresh timers
  });
}
