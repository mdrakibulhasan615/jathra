// T-051 off-device screenshots: Friends tab QR buttons, own-code sheet, scan screen, invalid code, camera denied.
// Run: flutter test test/app/t051_shots_test.dart --dart-define=SHOTS=true
// Output: .shots/t051_*.png (360 dp at DPR 1.5) and the contact sheets .shots/t051_sheet.png, t051_sheet_200.png.
// The camera is a fake: the preview is empty.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:summit_tracker/app/account/sync_controller.dart';
import 'package:summit_tracker/app/app_scope.dart';
import 'package:summit_tracker/app/bootstrap.dart';
import 'package:summit_tracker/app/friends/friends_tab.dart';
import 'package:summit_tracker/app/settings/settings_service.dart';
import 'package:summit_tracker/app/shell.dart';
import 'package:summit_tracker/data/data.dart';
import 'package:summit_tracker/design/design.dart';
import 'package:summit_tracker/sync/sync.dart';

import '../sync/sync_fakes.dart';
import 'friends_fakes.dart';
import 'helpers.dart';
import 'scanner_fake.dart';

const _shots = bool.fromEnvironment('SHOTS');
final _key = GlobalKey();
final _done = <String, Uint8List>{};
late FakeScanner _scanner;

Future<void> _wait(WidgetTester t) async {
  for (var i = 0; i < 4; i++) {
    await settle(t);
    await t.pump(const Duration(milliseconds: 300));
  }
}

Future<void> _tap(WidgetTester t, String label) async {
  final f = find.widgetWithText(AppButton, label);
  await t.ensureVisible(f);
  await _wait(t);
  await t.tap(f);
  await _wait(t);
}

Future<void> _save(WidgetTester t, String name) async {
  expect(t.takeException(), isNull, reason: name);
  final b = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await b.toImage(pixelRatio: 1.5);
    final png = (await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
    _done[name] = png;
    File('.shots/t051_$name.png')
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(png);
  });
}

/// Pumps the Friends tab in the shell, runs [body], then tears down.
Future<void> _open(WidgetTester t, double scale, String username, Future<void> Function() body,
    {double height = 780}) async {
  t.view.devicePixelRatio = 1.5;
  t.view.physicalSize = Size(360, height) * 1.5;
  addTearDown(t.view.reset);
  final db = AppDb.memory();
  final repo = DriftPlacesRepository(db);
  final auth = FakeAuth()..currentUserId = 'uid-email';
  final profile = FakeProfileRemote(auth)
    ..profiles['uid-email'] = FakeProfileRemote.profile(name: username, age: true);
  final account = SyncController(auth: auth, sync: SyncService(repo, FakeRemote(), db), repo: repo)..start();
  final s = AppServices(
    db: db,
    repo: repo,
    guest: GuestService(db),
    settings: SettingsService(db),
    countryNames: testNames,
    account: account,
    profileRemote: profile,
    friendsRemote: FakeFriendsRemote(auth),
  );
  await t.pumpWidget(RepaintBoundary(
    key: _key,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      builder: (c, w) => MediaQuery(
        data: MediaQuery.of(c).copyWith(
          textScaler: TextScaler.linear(scale),
          padding: const EdgeInsets.only(top: 32, bottom: 24),
          disableAnimations: true,
        ),
        child: AppScope(services: s, child: w!),
      ),
      home: const Shell(
        initialIndex: 3,
        mapTab: ColoredBox(color: Palette.mapLand),
        mountainsTab: SizedBox(),
        statsTab: SizedBox(),
        friendsTab: FriendsTab(),
        settingsTab: SizedBox(),
      ),
    ),
  ));
  await _wait(t);
  await body();
  account.dispose();
  await t.pumpWidget(const SizedBox());
  await closeDb(t, db);
}

void main() {
  setUpAll(loadAppFont);
  setUp(() {
    MobileScannerController.resetPlatformSessionOwner();
    MobileScannerPlatform.instance = _scanner = FakeScanner();
  });

  for (final (scale, x, name) in [(1.0, '', 'alice'), (2.0, '_200', 'w' * 30)]) {
    testWidgets('shots: friends tab $scale', (t) => _open(t, scale, name, () async {
          await _save(t, 'tab$x');
        }, height: scale == 1 ? 1100 : 1700), skip: !_shots);

    testWidgets('shots: own code $scale', (t) => _open(t, scale, name, () async {
          await _tap(t, 'My QR code');
          await _save(t, 'qr$x');
        }), skip: !_shots);

    testWidgets('shots: scan, invalid $scale', (t) => _open(t, scale, name, () async {
          await _tap(t, 'Scan QR code');
          await _save(t, 'scan$x');
          _scanner.scan('https://example.test');
          await _wait(t);
          await _save(t, 'invalid$x');
        }), skip: !_shots);

    testWidgets('shots: denied $scale', (t) => _open(t, scale, name, () async {
          _scanner.error = 'denied';
          await _tap(t, 'Scan QR code');
          await _save(t, 'denied$x');
        }), skip: !_shots);
  }

  // All shots side by side, so one look covers them.
  testWidgets('shots: contact sheet', (t) async {
    await t.runAsync(() async {
      for (final x in ['', '_200']) {
        final imgs = <ui.Image>[];
        for (final n in ['tab', 'qr', 'scan', 'invalid', 'denied']) {
          final png = _done['$n$x'];
          if (png != null) imgs.add((await (await ui.instantiateImageCodec(png)).getNextFrame()).image);
        }
        if (imgs.isEmpty) continue;
        final w = imgs.fold<int>(0, (a, i) => a + i.width + 16);
        final h = imgs.fold<int>(0, (a, i) => i.height > a ? i.height : a);
        final r = ui.PictureRecorder();
        final c = Canvas(r)..drawColor(const Color(0xFFFF00FF), BlendMode.src);
        var left = 0.0;
        for (final i in imgs) {
          c.drawImage(i, Offset(left, 0), Paint());
          left += i.width + 16;
        }
        final sheet = await r.endRecording().toImage(w, h);
        final png = await sheet.toByteData(format: ui.ImageByteFormat.png);
        File('.shots/t051_sheet$x.png').writeAsBytesSync(png!.buffer.asUint8List());
      }
    });
  }, skip: !_shots);
}
