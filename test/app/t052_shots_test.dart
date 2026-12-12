// T-052 off-device screenshots: Leaderboard button and screen at 360 x 800 dp.
// Run: flutter test test/app/t052_shots_test.dart --dart-define=SHOTS=true
// Output: .shots/t52_*.png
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
final _long = 'w' * 30;

const _me = LeaderEntry('uid-email', 'alice', countries: 20, summits: 1);
final _rows = [
  _me,
  const LeaderEntry('id-bob', 'bob', countries: 14, summits: 5),
  const LeaderEntry('id-cara', 'cara', countries: 14),
  LeaderEntry('id-long', _long, countries: 197, summits: 1234),
  const LeaderEntry('id-eve', 'eve', summits: 2),
  const LeaderEntry('id-dan', 'dan', countries: 0, summits: 0),
];

Future<void> _shot(
  WidgetTester t,
  String name, {
  required double scale,
  List<LeaderEntry>? rows,
  bool open = true,
  bool fail = false,
  bool bottom = false,
}) async {
  t.view.devicePixelRatio = 2.6;
  t.view.physicalSize = const Size(360 * 2.6, 800 * 2.6);
  addTearDown(t.view.reset);
  final db = AppDb.memory();
  final repo = DriftPlacesRepository(db);
  final auth = FakeAuth()..currentUserId = 'uid-email';
  final remote = FakeProfileRemote(auth);
  remote.profiles['uid-email'] = FakeProfileRemote.profile(name: 'alice', age: true);
  final friends = FakeFriendsRemote(auth)
    ..lists['uid-email'] = [FakeFriendsRemote.entry('bob', FriendState.friend)]
    ..leaderboards['uid-email'] = rows ?? _rows;
  if (fail) friends.failLeaderboard = const SocketException('x');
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
          textScaler: TextScaler.linear(scale),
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
  Future<void> wait() async {
    await settle(t);
    await t.pumpAndSettle();
    await settle(t);
    await t.pumpAndSettle();
  }

  await wait();
  final button = find.widgetWithText(AppButton, 'Leaderboard');
  await Scrollable.ensureVisible(t.element(button), alignment: 0.5);
  await wait();
  if (open) {
    await t.tap(button);
    await wait();
  }
  if (bottom) {
    await t.drag(find.byType(Scrollable).last, const Offset(0, -3000));
    await wait();
  }
  expect(t.takeException(), isNull);
  final b = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await b.toImage(pixelRatio: 1.5);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('.shots/t52_$name.png')
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  });
  account.dispose();
  await t.pumpWidget(const SizedBox());
  await closeDb(t, db);
}

void main() {
  setUpAll(loadAppFont);
  const skip = !_shots;

  for (final (tag, scale) in [('10', 1.0), ('20', 2.0)]) {
    testWidgets('shots: button $tag', (t) => _shot(t, 'button_$tag', scale: scale, open: false), skip: skip);
    testWidgets('shots: countries $tag', (t) => _shot(t, 'countries_$tag', scale: scale), skip: skip);
    testWidgets('shots: countries bottom $tag',
        (t) => _shot(t, 'countries_bottom_$tag', scale: scale, bottom: true), skip: skip);
    testWidgets('shots: only self $tag', (t) => _shot(t, 'self_$tag', scale: scale, rows: const [_me]), skip: skip);
    testWidgets('shots: error $tag', (t) => _shot(t, 'error_$tag', scale: scale, fail: true), skip: skip);
  }
}
