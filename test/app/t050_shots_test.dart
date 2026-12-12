// T-050 off-device screenshots: owner viewer (switch off/on), friend photos grid, friend viewer, report dialog.
// Run: flutter test test/app/t050_shots_test.dart --dart-define=SHOTS=true
// Output: .shots/t050_*.png (360 dp at DPR 1.5) and the contact sheet .shots/t050_sheet.png.
// Photos are drawn images served by a fake HTTP client (no network).
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/app/account/sync_controller.dart';
import 'package:summit_tracker/app/friends/friend_profile_view.dart';
import 'package:summit_tracker/data/data.dart';
import 'package:summit_tracker/design/design.dart';
import 'package:summit_tracker/photos/photo_gallery.dart';
import 'package:summit_tracker/photos/photo_store.dart';
import 'package:summit_tracker/social/friends_remote.dart';
import 'package:summit_tracker/sync/sync.dart';

import '../sync/sync_fakes.dart';
import 'fakes.dart';
import 'friends_fakes.dart';
import 'helpers.dart';

const _shots = bool.fromEnvironment('SHOTS');
final _key = GlobalKey();
final _done = <String, Uint8List>{};
late Uint8List _photo;

class _Client implements HttpClient {
  @override
  Future<HttpClientRequest> getUrl(Uri url) async => _Request();
  @override
  dynamic noSuchMethod(Invocation i) => null;
}

class _Request implements HttpClientRequest {
  @override
  Future<HttpClientResponse> close() async => _Response();
  @override
  dynamic noSuchMethod(Invocation i) => null;
}

class _Response extends Stream<List<int>> implements HttpClientResponse {
  @override
  int get statusCode => 200;
  @override
  int get contentLength => _photo.length;
  @override
  HttpClientResponseCompressionState get compressionState => HttpClientResponseCompressionState.notCompressed;
  @override
  StreamSubscription<List<int>> listen(void Function(List<int>)? onData, {Function? onError, void Function()? onDone, bool? cancelOnError}) =>
      Stream<List<int>>.value(_photo).listen(onData, onError: onError, onDone: onDone, cancelOnError: cancelOnError);
  @override
  dynamic noSuchMethod(Invocation i) => null;
}

Future<Uint8List> _png(int w, int h, void Function(Canvas c) draw) async {
  final r = ui.PictureRecorder();
  draw(Canvas(r));
  final img = await r.endRecording().toImage(w, h);
  return (await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
}

/// Lets drift, routes and image decoding (real async) finish.
Future<void> _wait(WidgetTester t) async {
  for (var i = 0; i < 4; i++) {
    await settle(t);
    await t.pump(const Duration(milliseconds: 300));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
  }
}

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pump();
  await t.tap(f);
  await _wait(t);
}

Future<void> _save(WidgetTester t, String name) async {
  expect(t.takeException(), isNull);
  final b = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await b.toImage(pixelRatio: 1.5);
    final png = (await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
    _done[name] = png;
    File('.shots/t050_$name.png')
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(png);
  });
}

Future<void> _pump(WidgetTester t, Widget home, {double scale = 1, Size size = const Size(360, 780)}) async {
  debugNetworkImageHttpClientProvider = _Client.new;
  t.view.devicePixelRatio = 1.5;
  t.view.physicalSize = size * 1.5;
  addTearDown(t.view.reset);
  await t.pumpWidget(RepaintBoundary(
    key: _key,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      builder: (c, w) => MediaQuery(
        data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale), disableAnimations: true),
        child: w!,
      ),
      home: home,
    ),
  ));
  await _wait(t);
}

Future<void> _end(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  imageCache.clear();
  debugNetworkImageHttpClientProvider = null;
}

Future<void> _owner(WidgetTester t, {double scale = 1, String suffix = ''}) async {
  final s = FakePhotoStore()..photos.add(FakePhotoStore.make('a'));
  await _pump(
    t,
    Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(top: 280),
        child: PhotoGallery(placeId: 'place:MYS', store: s, onAdd: (_) async => false),
      ),
    ),
    scale: scale,
  );
  await _tap(t, find.byKey(const Key('photo-a'))); // expand
  await _tap(t, find.byKey(const Key('photo-a'))); // open
  await _save(t, 'owner_off$suffix');
  await _tap(t, find.text('Share with friends'));
  await _save(t, 'owner_on$suffix');
  await _end(t);
}

Future<void> _friend(WidgetTester t, {double scale = 1, String suffix = ''}) async {
  final db = AppDb.memory();
  await db.into(db.peaks).insert(PeaksCompanion.insert(id: 'peak:Q2', name: 'Kinabalu', height: 4095, lat: 0, lon: 0));
  final repo = DriftPlacesRepository(db);
  final auth = FakeAuth()..currentUserId = 'uid-email';
  final friends = FakeFriendsRemote(auth)
    ..friendProfiles['id-erin'] = const FriendProfile(
      username: 'erin',
      countries: {'MYS': PlaceStatus.lived, 'FRA': PlaceStatus.been},
      summits: ['peak:Q2'],
      wishlist: [],
    );
  final c = SyncController(auth: auth, sync: SyncService(repo, FakeRemote(), db), repo: repo)..start();
  final store = FakePhotoStore()
    ..shared['id-erin'] = [
      for (final id in ['a', 'b', 'c', 'd', 'e'])
        FakePhotoStore.make(id, placeId: id == 'b' ? 'peak:Q2' : 'place:MYS', visibility: PhotoVisibility.friends),
    ]
    ..broken.add('u/e_t.jpg');
  await _pump(t, const Scaffold(), scale: scale, size: const Size(360, 1100));
  unawaited(Navigator.of(t.element(find.byType(Scaffold))).push(MaterialPageRoute<void>(
    builder: (_) => FriendProfileView(
      userId: 'id-erin',
      username: 'erin',
      account: c,
      remote: friends,
      peaks: DriftPeaksRepository(db),
      countryNames: testNames,
      photos: store,
    ),
  )));
  await _wait(t);
  await _save(t, 'grid$suffix');
  t.view.physicalSize = const Size(360, 780) * 1.5;
  await _wait(t);
  await _tap(t, find.byKey(const Key('friend-photo-a')));
  await _save(t, 'friend_viewer$suffix');
  await _tap(t, find.byKey(const Key('photo-viewer-report')));
  await _save(t, 'report$suffix');
  c.dispose();
  await _end(t);
  await closeDb(t, db);
}

void main() {
  setUpAll(() async {
    await loadAppFont();
    if (!_shots) return;
    _photo = await _png(300, 400, (c) {
      c.drawRect(const Rect.fromLTWH(0, 0, 300, 400), Paint()..color = const Color(0xFF7FB2E5));
      c.drawCircle(const Offset(220, 90), 34, Paint()..color = const Color(0xFFFFD166));
      c.drawPath(Path()..addPolygon(const [Offset(0, 320), Offset(130, 150), Offset(300, 340)], true), Paint()..color = const Color(0xFF4A6B57));
      c.drawRect(const Rect.fromLTWH(0, 310, 300, 90), Paint()..color = const Color(0xFF2F4A3C));
    });
  });

  testWidgets('shots: owner viewer', _owner, skip: !_shots);
  testWidgets('shots: friend grid, viewer, report', _friend, skip: !_shots);
  testWidgets('shots: owner viewer, large text', (t) => _owner(t, scale: 2, suffix: '_200'), skip: !_shots);
  testWidgets('shots: friend flow, large text', (t) => _friend(t, scale: 2, suffix: '_200'), skip: !_shots);

  // All shots side by side, so one look covers them.
  testWidgets('shots: contact sheet', (t) async {
    await t.runAsync(() async {
      for (final (file, suffix) in [('sheet', ''), ('sheet_200', '_200')]) {
        final imgs = <ui.Image>[];
        for (final n in ['owner_off', 'owner_on', 'grid', 'friend_viewer', 'report']) {
          final png = _done['$n$suffix'];
          if (png != null) imgs.add((await (await ui.instantiateImageCodec(png)).getNextFrame()).image);
        }
        if (imgs.isEmpty) continue;
        final w = imgs.fold<int>(0, (a, i) => a + i.width + 16);
        final h = imgs.fold<int>(0, (a, i) => i.height > a ? i.height : a);
        final sheet = await _png(w, h, (c) {
          c.drawRect(Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()), Paint()..color = const Color(0xFFFF00FF));
          var x = 0.0;
          for (final i in imgs) {
            c.drawImage(i, Offset(x, 0), Paint());
            x += i.width + 16;
          }
        });
        File('.shots/t050_$file.png').writeAsBytesSync(sheet);
      }
    });
  }, skip: !_shots);
}
