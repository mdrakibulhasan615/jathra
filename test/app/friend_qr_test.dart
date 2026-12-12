// T-051 QR: payload parse, own-code sheet, scan -> confirm -> the username send path, camera errors.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:summit_tracker/app/account/sync_controller.dart';
import 'package:summit_tracker/app/app_scope.dart';
import 'package:summit_tracker/app/bootstrap.dart';
import 'package:summit_tracker/app/friends/friend_qr.dart';
import 'package:summit_tracker/app/friends/friend_qr_views.dart';
import 'package:summit_tracker/app/friends/friends_tab.dart';
import 'package:summit_tracker/app/settings/settings_service.dart';
import 'package:summit_tracker/data/data.dart';
import 'package:summit_tracker/design/design.dart';
import 'package:summit_tracker/sync/sync.dart';

import '../sync/sync_fakes.dart';
import 'friends_fakes.dart';
import 'helpers.dart';
import 'scanner_fake.dart';

Finder _button(String label) => find.widgetWithText(AppButton, label);

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pump();
  await t.tap(f);
  await settle(t);
}

void main() {
  late FakeScanner scanner;
  setUp(() {
    MobileScannerController.resetPlatformSessionOwner();
    MobileScannerPlatform.instance = scanner = FakeScanner();
  });

  test('parse: only the exact prefix and username rule', () {
    expect(parseFriendQr(friendQrPayload('bob_9')), 'bob_9');
    for (final bad in [
      null, '', 'bob', 'jathra:u:', 'jathra:u:ab', 'jathra:u:${'a' * 31}', 'jathra:u:Bob', 'jathra:u:bob\n',
      'jathra:u:bob x', ' jathra:u:bob', 'JATHRA:U:bob', 'https://x.test/jathra:u:bob',
    ]) {
      expect(parseFriendQr(bad), isNull, reason: '$bad');
    }
  });

  late FakeAuth auth;

  Future<(FakeFriendsRemote, Future<void> Function())> open(WidgetTester t, {double scale = 1}) async {
    t.view.physicalSize = const Size(360, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final db = AppDb.memory();
    final repo = DriftPlacesRepository(db);
    auth = FakeAuth()..currentUserId = 'uid-email';
    final profile = FakeProfileRemote(auth)
      ..profiles['uid-email'] = FakeProfileRemote.profile(name: 'alice', age: true);
    final friends = FakeFriendsRemote(auth)..known.add('bob');
    final c = SyncController(auth: auth, sync: SyncService(repo, FakeRemote(), db), repo: repo)..start();
    final s = AppServices(
      db: db,
      repo: repo,
      guest: GuestService(db),
      settings: SettingsService(db),
      countryNames: testNames,
      account: c,
      profileRemote: profile,
      friendsRemote: friends,
    );
    await t.pumpWidget(MaterialApp(
      theme: buildTheme(),
      builder: (ctx, w) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(textScaler: TextScaler.linear(scale), disableAnimations: true),
        child: AppScope(services: s, child: w!),
      ),
      home: const FriendsTab(),
    ));
    await settle(t);
    return (
      friends,
      () async {
        c.dispose();
        await t.pumpWidget(const SizedBox());
        await closeDb(t, db);
      }
    );
  }

  testWidgets('own code sheet; camera does not start on the tab', (t) async {
    final (_, close) = await open(t);
    await _tap(t, _button('My QR code'));
    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.bySemanticsLabel('QR code for @alice'), findsOneWidget);
    expect(scanner.starts, 0);
    expect(t.takeException(), isNull);
    await close();
  });

  testWidgets('valid code: one confirm, then send; camera stops', (t) async {
    final (friends, close) = await open(t);
    await _tap(t, _button('Scan QR code'));
    expect(scanner.starts, 1);
    expect(find.text('Point the camera at a friend\'s Jathra QR code.'), findsOneWidget);
    scanner.scan('jathra:u:bob');
    scanner.scan('jathra:u:bob');
    await settle(t);
    await t.pump(const Duration(seconds: 1)); // page exit
    await t.pump();
    expect(find.byType(ScanQrScreen), findsNothing);
    expect(scanner.running, isFalse);
    expect(find.text('Send request to @bob?'), findsOneWidget);
    expect(friends.count('send'), 0);
    await _tap(t, find.descendant(of: find.byType(GlassDialog), matching: _button('Send request')));
    expect(friends.calls.where((c) => c.startsWith('send')), ['send uid-email bob']);
    expect(find.text('Request sent to @bob.'), findsOneWidget);
    await close();
  });

  testWidgets('cancel on the confirm dialog sends nothing', (t) async {
    final (friends, close) = await open(t);
    await _tap(t, _button('Scan QR code'));
    scanner.scan('jathra:u:bob');
    await settle(t);
    await _tap(t, _button('Cancel'));
    expect(friends.count('send'), 0);
    await close();
  });

  testWidgets('invalid code: message, camera stays on, no send', (t) async {
    final (friends, close) = await open(t);
    await _tap(t, _button('Scan QR code'));
    scanner.scan('https://evil.test/bob');
    await settle(t);
    expect(find.text('This is not a Jathra friend code.'), findsOneWidget);
    expect(find.byType(ScanQrScreen), findsOneWidget);
    expect(find.byType(GlassDialog), findsNothing);
    expect(scanner.running, isTrue);
    expect(friends.count('send'), 0);
    await close();
  });

  testWidgets('permission denied: message; retry only by button or after Settings', (t) async {
    scanner.error = 'denied';
    final (_, close) = await open(t, scale: 2);
    await _tap(t, _button('Scan QR code'));
    expect(find.text('Camera access is off'), findsOneWidget);
    expect(t.takeException(), isNull);
    // The permission dialog only makes the app inactive: no new request.
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await settle(t);
    expect(scanner.starts, 1);
    scanner.error = null;
    for (final s in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      t.binding.handleAppLifecycleStateChanged(s);
    }
    await settle(t);
    expect(scanner.starts, 2);
    expect(scanner.running, isTrue);
    expect(find.text('Camera access is off'), findsNothing);
    // Leaving the app stops the camera; coming back starts it.
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await settle(t);
    expect(scanner.running, isFalse);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await settle(t);
    expect(scanner.running, isTrue);
    await close();
    expect(scanner.running, isFalse);
  });

  testWidgets('camera error: try again, or type a username', (t) async {
    scanner.error = 'broken';
    final (_, close) = await open(t);
    await _tap(t, _button('Scan QR code'));
    expect(find.text('Camera did not start'), findsOneWidget);
    await _tap(t, _button('Try again'));
    expect(scanner.starts, 2);
    await _tap(t, _button('Type a username instead'));
    await t.pump(const Duration(seconds: 1)); // page exit
    await t.pump();
    expect(find.byType(ScanQrScreen), findsNothing);
    await close();
  });

  testWidgets('back while the camera starts: camera ends off, no error', (t) async {
    final gate = scanner.startGate = Completer<void>();
    final (_, close) = await open(t);
    await _tap(t, _button('Scan QR code'));
    expect(find.text('Starting camera…'), findsOneWidget);
    await t.pageBack();
    await settle(t);
    await t.pump(const Duration(seconds: 1)); // page exit
    await t.pump();
    expect(find.byType(ScanQrScreen), findsNothing);
    gate.complete();
    await settle(t);
    expect(scanner.running, isFalse);
    expect(t.takeException(), isNull);
    await close();
  });

  testWidgets('account switch while scanning or confirming sends nothing', (t) async {
    final (friends, close) = await open(t);
    await _tap(t, _button('Scan QR code'));
    unawaited(auth.signInGoogle());
    await settle(t);
    scanner.scan('jathra:u:bob');
    await settle(t);
    await t.pump(const Duration(seconds: 1));
    await t.pump();
    expect(find.byType(ScanQrScreen), findsNothing);
    expect(find.byType(GlassDialog), findsNothing);
    expect(scanner.running, isFalse);

    unawaited(auth.signInEmail('', ''));
    await settle(t);
    await _tap(t, _button('Scan QR code'));
    scanner.scan('jathra:u:bob');
    await settle(t);
    expect(find.byType(GlassDialog), findsOneWidget);
    unawaited(auth.signInGoogle());
    await settle(t);
    await _tap(t, find.descendant(of: find.byType(GlassDialog), matching: _button('Send request')));
    expect(friends.count('send'), 0);
    expect(t.takeException(), isNull);
    await close();
  });

  testWidgets('scan is off while a send runs; unknown user gets the username error', (t) async {
    final (friends, close) = await open(t);
    final gate = friends.actionGate = Completer<void>();
    await _tap(t, _button('Scan QR code'));
    scanner.scan('jathra:u:nobody');
    await settle(t);
    await t.tap(find.descendant(of: find.byType(GlassDialog), matching: _button('Send request')));
    await t.pump(const Duration(seconds: 1));
    await t.pump();
    expect(t.widget<AppButton>(_button('Scan QR code')).onPressed, isNull);
    gate.complete();
    await settle(t);
    expect(find.text('No user has that username.'), findsOneWidget);
    expect(t.widget<AppButton>(_button('Scan QR code')).onPressed, isNotNull);
    await close();
  });
}
