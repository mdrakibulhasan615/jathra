// T-047 off-device screenshots: block, report, blocked list, suspended, support row at 360 dp.
// Run: flutter test test/app/t047_shots_test.dart --dart-define=SHOTS=true
// Output: .shots/t47_*.png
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
import 'package:summit_tracker/app/settings/settings_tab_view.dart';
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
  double scale = 1.3,
  double keyboard = 0,
  double height = 800,
  int tab = 3,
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
          textScaler: TextScaler.linear(scale),
          padding: EdgeInsets.only(top: 40, bottom: keyboard > 0 ? 0 : 24),
          viewInsets: EdgeInsets.only(bottom: keyboard),
          disableAnimations: true,
        ),
        // The keyboard stand-in shows what the real one covers.
        child: Stack(children: [
          AppScope(services: s, child: w!),
          if (keyboard > 0)
            Positioned(left: 0, right: 0, bottom: 0, height: keyboard, child: const ColoredBox(color: Color(0xFF555555))),
        ]),
      ),
      home: Shell(
        initialIndex: tab,
        mapTab: const ColoredBox(color: Palette.mapLand),
        mountainsTab: const SizedBox(),
        statsTab: const SizedBox(),
        friendsTab: const FriendsTab(),
        settingsTab: SettingsTabView(
          includeTerritories: true,
          onIncludeTerritories: (_) {},
          onBulkAdd: () {},
          onCredits: () {},
          onDeleteAll: () {},
        ),
      ),
    ),
  ));
  await settle(t);
  await t.pumpAndSettle();
  if (then != null) await then();
  expect(t.takeException(), isNull);
  final b = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await b.toImage(pixelRatio: 1.5);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('.shots/t47_$name.png')
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  });
  account.dispose();
  await t.pumpWidget(const SizedBox());
  await closeDb(t, db);
}

final _e = FakeFriendsRemote.entry;

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f.first);
  await t.pumpAndSettle();
  await t.tap(f.first);
  await settle(t);
  await t.pumpAndSettle();
}

/// Scrolls every scrollable that holds [f] so that [f] is on screen.
Future<void> _show(WidgetTester t, Finder f) async {
  await t.ensureVisible(f.first);
  await t.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFont);
  const skip = !_shots;
  final long = 'q' * 30;
  final rows = [
    _e('w' * 30, FriendState.incoming),
    _e('m' * 30, FriendState.outgoing),
    _e(long, FriendState.friend),
  ];
  void blocks(FakeFriendsRemote f) =>
      f.blocks['uid-email'] = [BlockedUser('id-b', 'b' * 30), const BlockedUser('id-n', null)];

  Future<void> more(WidgetTester t) => _tap(t, find.byKey(Key('friend-more-id-$long')));

  Future<void> report(WidgetTester t) async {
    await more(t);
    await _tap(t, find.text('Report @$long'));
  }

  for (final (tag, scale) in [('13', 1.3), ('20', 2.0)]) {
    final one = [_e(long, FriendState.friend)];
    testWidgets('shots: rows $tag', (t) => _shot(t, 'rows_$tag', entries: rows, setup: blocks, scale: scale), skip: skip);
    testWidgets('shots: blocked section $tag',
        (t) => _shot(t, 'blocked_$tag', entries: rows, setup: blocks, scale: scale, then: () => _show(t, find.text('Unblock').last)),
        skip: skip);
    testWidgets('shots: more sheet $tag', (t) => _shot(t, 'sheet_$tag', entries: one, scale: scale, then: () => more(t)),
        skip: skip);
    testWidgets('shots: block dialog $tag', (t) => _shot(t, 'block_$tag', entries: one, scale: scale, then: () async {
          await more(t);
          await _tap(t, find.text('Block @$long'));
        }), skip: skip);
    testWidgets('shots: report dialog keyboard $tag',
        (t) => _shot(t, 'report_kb_$tag', entries: one, scale: scale, keyboard: 300, then: () => report(t)),
        skip: skip);
    testWidgets('shots: report dialog keyboard, end $tag',
        (t) => _shot(t, 'report_kb_end_$tag', entries: one, scale: scale, keyboard: 300,
            setup: (f) => f.failReport = FriendRequestException(FriendRequestError.reportLimit), then: () async {
          await report(t);
          await _tap(t, find.text('Spam'));
          await _tap(t, find.text('Report and block'));
          await _show(t, find.text('Report and block'));
        }), skip: skip);
    testWidgets('shots: settings support $tag',
        (t) => _shot(t, 'support_$tag', scale: scale, tab: 4, then: () => _show(t, find.byKey(const Key('support-row')))),
        skip: skip);
    testWidgets('shots: suspended send $tag',
        (t) => _shot(t, 'susp_send_$tag', scale: scale,
            setup: (f) => f.failSend = FriendRequestException(FriendRequestError.suspended), then: () async {
          await t.enterText(find.byType(EditableText), 'dan');
          await t.pumpAndSettle();
          await _tap(t, find.text('Send request'));
          await _show(t, find.textContaining('suspended'));
        }), skip: skip);
    testWidgets('shots: suspended accept $tag',
        (t) => _shot(t, 'susp_accept_$tag', entries: [_e('dan', FriendState.incoming)], scale: scale,
            setup: (f) => f.failAccept = FriendRequestException(FriendRequestError.suspended), then: () async {
          await _tap(t, find.text('Accept'));
          await _show(t, find.textContaining('suspended'));
        }), skip: skip);
  }
}
