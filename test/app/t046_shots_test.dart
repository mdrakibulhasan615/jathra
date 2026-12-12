// T-046 off-device screenshots: requests, friends, badge at 360 dp and 1.3x text (frosted fallback).
// Run: flutter test test/app/t046_shots_test.dart --dart-define=SHOTS=true
// Output: .shots/t46_*.png
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/app/account/sync_controller.dart';
import 'package:summit_tracker/app/app_scope.dart';
import 'package:summit_tracker/app/bootstrap.dart';
import 'package:summit_tracker/app/friends/friends_tab.dart';
import 'package:summit_tracker/app/settings/settings_service.dart';
import 'package:summit_tracker/app/shell.dart';
import 'package:summit_tracker/data/data.dart';
import 'package:summit_tracker/design/design.dart';
import 'package:summit_tracker/social/friends_remote.dart';
import 'package:summit_tracker/sync/sync.dart';

import '../sync/sync_fakes.dart';
import 'friends_fakes.dart';
import 'helpers.dart';

const _shots = bool.fromEnvironment('SHOTS');
final _key = GlobalKey();

Future<void> _shot(
  WidgetTester t,
  String name, {
  List<FriendEntry> entries = const [],
  double height = 800,
  void Function(FakeFriendsRemote f)? setup,
  Future<void> Function()? then,
}) async {
  t.view.devicePixelRatio = 2.6;
  t.view.physicalSize = Size(360 * 2.6, height * 2.6);
  addTearDown(t.view.reset);
  final db = AppDb.memory();
  final repo = DriftPlacesRepository(db);
  final auth = FakeAuth()..currentUserId = 'uid-email';
  final remote = FakeProfileRemote(auth);
  remote.profiles['uid-email'] = FakeProfileRemote.profile(name: 'w' * 30, age: true);
  final friends = FakeFriendsRemote(auth)..lists['uid-email'] = List.of(entries);
  setup?.call(friends);
  final account = SyncController(auth: auth, sync: SyncService(repo, FakeRemote(), db), repo: repo)..start();
  final s = AppServices(
    db: db,
    repo: repo,
    guest: GuestService(db),
    settings: SettingsService(db),
    countryNames: testNames,
    account: account,
    profileRemote: remote,
    friendsRemote: friends,
  );
  await t.pumpWidget(RepaintBoundary(
    key: _key,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      builder: (c, w) => MediaQuery(
        data: MediaQuery.of(c).copyWith(
          textScaler: const TextScaler.linear(1.3),
          padding: const EdgeInsets.only(top: 40, bottom: 24),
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
  await settle(t);
  await t.pumpAndSettle();
  if (then != null) await then();
  expect(t.takeException(), isNull);
  final b = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await b.toImage(pixelRatio: t.view.devicePixelRatio);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('.shots/t46_$name.png')
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  });
  account.dispose();
  await t.pumpWidget(const SizedBox());
  await closeDb(t, db);
}

final _e = FakeFriendsRemote.entry;

Future<void> _tapShow(WidgetTester t, String label) async {
  await t.ensureVisible(find.text(label).first);
  await t.pumpAndSettle();
  await t.tap(find.text(label).first);
  await settle(t);
  await t.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFont);
  const skip = !_shots;
  final full = [
    _e('w' * 30, FriendState.incoming),
    _e('dan', FriendState.incoming),
    _e('m' * 30, FriendState.outgoing),
    _e('q' * 30, FriendState.friend),
    _e('erin', FriendState.friend),
  ];

  testWidgets('shots: top, badge', (t) => _shot(t, 'top', entries: full), skip: skip);
  testWidgets('shots: whole list', (t) => _shot(t, 'full', entries: full, height: 1400), skip: skip);
  testWidgets('shots: end of list', (t) => _shot(t, 'end', entries: full, then: () async {
    await t.drag(find.text('Add a friend'), const Offset(0, -2000));
    await t.pumpAndSettle();
  }), skip: skip);
  testWidgets('shots: dialog', (t) => _shot(t, 'dialog', entries: [_e('q' * 30, FriendState.friend)], height: 640,
      then: () => _tapShow(t, 'Remove')), skip: skip);
  testWidgets('shots: send error', (t) => _shot(t, 'error', height: 640, then: () async {
    await t.enterText(find.byType(EditableText), 'nobody');
    await t.pumpAndSettle();
    await _tapShow(t, 'Send request');
  }), skip: skip);
  testWidgets('shots: list fail', (t) => _shot(t, 'fail', height: 800, setup: (f) => f.failList = const SocketException('x')), skip: skip);
}
