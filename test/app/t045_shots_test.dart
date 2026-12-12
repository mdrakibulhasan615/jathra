// T-045 off-device screenshots of the Friends tab in the 5-tab shell (frosted fallback: no shader filters).
// Run: flutter test test/app/t045_shots_test.dart --dart-define=SHOTS=true
// Output: .shots/t45_*.png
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
import 'package:summit_tracker/sync/sync.dart';

import '../sync/sync_fakes.dart';
import 'friends_fakes.dart';
import 'helpers.dart';

const _shots = bool.fromEnvironment('SHOTS');
final _key = GlobalKey();

Future<void> _shot(
  WidgetTester t,
  String name, {
  String? uid = 'uid-email',
  double scale = 1,
  void Function(FakeProfileRemote r)? setup,
  Future<void> Function()? then,
}) async {
  t.view.devicePixelRatio = 2.6;
  t.view.physicalSize = scale > 1 ? const Size(936, 1664) : const Size(1071.2, 2379); // 360x640 / 412x915 dp
  addTearDown(t.view.reset);
  final db = AppDb.memory();
  final repo = DriftPlacesRepository(db);
  final auth = FakeAuth()..currentUserId = uid;
  final remote = FakeProfileRemote(auth);
  setup?.call(remote);
  final account = SyncController(auth: auth, sync: SyncService(repo, FakeRemote(), db), repo: repo)..start();
  final s = AppServices(
    db: db,
    repo: repo,
    guest: GuestService(db),
    settings: SettingsService(db),
    countryNames: testNames,
    account: account,
    profileRemote: remote,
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
    File('.shots/t45_$name.png')
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  });
  account.dispose();
  await t.pumpWidget(const SizedBox());
  await closeDb(t, db);
}

void _age(FakeProfileRemote r) => r.profiles['uid-email'] = FakeProfileRemote.profile(age: true);

Future<void> _takenName(WidgetTester t) async {
  await t.enterText(find.byType(EditableText), 'anna_1');
  await t.pumpAndSettle();
  await t.ensureVisible(find.text('Save username'));
  await t.tap(find.text('Save username'));
  await settle(t);
  await t.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFont);
  final skip = !_shots;

  for (final (suffix, scale) in [('', 1.0), ('_200', 2.0)]) {
    testWidgets('shots: guest$suffix', (t) => _shot(t, 'guest$suffix', uid: null, scale: scale), skip: skip);
    testWidgets('shots: age$suffix', (t) => _shot(t, 'age$suffix', scale: scale), skip: skip);
    testWidgets('shots: username error$suffix', (t) => _shot(t, 'username_error$suffix', scale: scale, setup: (r) {
      _age(r);
      r.taken.add('anna_1');
    }, then: () => _takenName(t)), skip: skip);
    testWidgets('shots: ready$suffix', (t) => _shot(t, 'ready$suffix', scale: scale, setup: (r) {
      r.profiles['uid-email'] = FakeProfileRemote.profile(name: scale > 1 ? 'w' * 30 : 'anna_1', age: true);
    }), skip: skip);
    testWidgets('shots: load fail$suffix', (t) => _shot(t, 'load_fail$suffix', scale: scale, setup: (r) {
      r.failLoad = const SocketException('x');
    }), skip: skip);
  }
}
