// T-048 off-device screenshots: friend profile (full, hidden, notFound) and the hide switches at 360 x 800 dp.
// Run: flutter test test/app/t048_shots_test.dart --dart-define=SHOTS=true
// Output: .shots/t48_*.png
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

/// [scrolls]: shot name suffix and the text to bring on screen before it (null = no scroll).
Future<void> _shot(
  WidgetTester t,
  String name, {
  required double scale,
  FriendProfile? profile,
  bool open = true,
  List<(String, Finder?)> scrolls = const [('', null)],
}) async {
  t.view.devicePixelRatio = 2.6;
  t.view.physicalSize = const Size(360 * 2.6, 800 * 2.6);
  addTearDown(t.view.reset);
  final db = AppDb.memory();
  for (final (id, peak, height) in [
    ('peak:Q1', 'Mount Kinabalu', 4095),
    ('peak:Q2', 'Gunung Tahan', 2187),
    ('peak:Q3', 'Aiguille du Midi North Summit of the Mont Blanc Massif', 3842),
    ('peak:Q4', 'Fuji', 3776),
  ]) {
    await db.into(db.peaks).insert(PeaksCompanion.insert(id: id, name: peak, height: height, lat: 0, lon: 0));
  }
  final repo = DriftPlacesRepository(db);
  final auth = FakeAuth()..currentUserId = 'uid-email';
  final remote = FakeProfileRemote(auth);
  remote.profiles['uid-email'] = FakeProfileRemote.profile(name: 'alice', age: true, hideSummits: true);
  final friends = FakeFriendsRemote(auth)..lists['uid-email'] = [FakeFriendsRemote.entry(_long, FriendState.friend)];
  if (profile != null) friends.friendProfiles['id-$_long'] = profile;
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
  if (open) {
    final row = find.byKey(Key('friend-open-id-$_long'));
    // Centre the row: at 2x it starts under the bottom pill.
    await Scrollable.ensureVisible(t.element(row), alignment: 0.5);
    await wait();
    await t.tap(row);
    await wait();
  }
  for (final (suffix, target) in scrolls) {
    if (target != null) {
      await t.ensureVisible(target);
      await wait();
    }
    expect(t.takeException(), isNull);
    final b = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    await t.runAsync(() async {
      final img = await b.toImage(pixelRatio: 1.5);
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      File('.shots/t48_$name$suffix.png')
        ..parent.createSync(recursive: true)
        ..writeAsBytesSync(png!.buffer.asUint8List());
    });
  }
  account.dispose();
  await t.pumpWidget(const SizedBox());
  await closeDb(t, db);
}

void main() {
  setUpAll(loadAppFont);
  const skip = !_shots;
  final full = FriendProfile(
    username: _long,
    countries: const {'MYS': PlaceStatus.been, 'FRA': PlaceStatus.been, 'MLI': PlaceStatus.been, 'MLT': PlaceStatus.lived},
    summits: const ['peak:Q1', 'peak:Q2', 'peak:Q3', 'peak:Q999'],
    wishlist: const ['peak:Q4'],
  );

  for (final (tag, scale) in [('10', 1.0), ('20', 2.0)]) {
    testWidgets('shots: profile full $tag', (t) => _shot(t, 'full_$tag', scale: scale, profile: full, scrolls: [
          ('_a', null),
          ('_b', find.text('Mount Kinabalu').last),
          ('_c', find.text('Fuji')),
          ('_d', find.text('Summits').first),
        ]), skip: skip);
    testWidgets('shots: profile hidden $tag',
        (t) => _shot(t, 'hidden_$tag', scale: scale, profile: FriendProfile(username: _long)), skip: skip);
    testWidgets('shots: profile not found $tag', (t) => _shot(t, 'notfound_$tag', scale: scale), skip: skip);
    testWidgets('shots: switches $tag',
        (t) => _shot(t, 'switches_$tag', scale: scale, open: false, scrolls: [('', find.text('Hide my summits'))]),
        skip: skip);
  }
}
