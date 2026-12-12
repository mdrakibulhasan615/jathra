// T-011 off-device screenshots of the account UI (frosted fallback: flutter test has no shader filters).
// Run: flutter test test/app/t011_shots_test.dart --dart-define=SHOTS=true
// Output: .shots/t11_*.png (360 x 915 dp at DPR 2.6).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/app/account/account_views.dart';
import 'package:summit_tracker/app/backup/backup_banner.dart';
import 'package:summit_tracker/app/map/map_session.dart' show MapLook;
import 'package:summit_tracker/app/map/map_tab_view.dart';
import 'package:summit_tracker/app/settings/settings_tab_view.dart';
import 'package:summit_tracker/app/shell.dart';
import 'package:summit_tracker/app/stats/stats_tab_view.dart';
import 'package:summit_tracker/design/design.dart';

import 'helpers.dart';

const _shots = bool.fromEnvironment('SHOTS');
final _key = GlobalKey();

/// Dark map stand-in with land blocks, three marked "countries" and white "labels" (to judge text over the map).
class _FakeMap extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    c.drawRect(Offset.zero & s, Paint()..color = Palette.mapWater);
    final land = Paint()..color = Palette.mapLand;
    for (var i = 0; i < 14; i++) {
      final x = (i * 97 % 360).toDouble(), y = (i * 173 % 900).toDouble();
      c.drawRRect(RRect.fromLTRBR(x, y, x + 140, y + 110, const Radius.circular(30)), land);
    }
    final marks = [Palette.been, Palette.lived, Palette.wishlist];
    for (var i = 0; i < 3; i++) {
      c.drawCircle(Offset(80.0 + i * 100, 220.0 + i * 120), 40, Paint()..color = marks[i].withValues(alpha: MapFill.tintLow));
    }
    final label = Paint()..color = const Color(0xCCFFFFFF);
    for (var i = 0; i < 8; i++) {
      c.drawRect(Rect.fromLTWH((i * 131 % 300).toDouble(), 60.0 + i * 95, 70, 6), label);
    }
  }

  @override
  bool shouldRepaint(_FakeMap old) => false;
}

Widget _shell({int tab = 0, Widget? banner, Widget? settings}) => Shell(
  initialIndex: tab,
  mapTab: MapTabView(
    mapSlot: CustomPaint(painter: _FakeMap()),
    look: ValueNotifier(MapLook.flat),
    onMapChoice: () {},
    onSearch: () {},
    onZoomIn: () {},
    onZoomOut: () {},
    banner: banner,
  ),
  mountainsTab: const SizedBox(),
  statsTab: StatsTabView(countries: '12 of 197', percent: '6.1%', continents: '3 of 6', includeTerritories: false, onShare: () {}),
  settingsTab: settings ?? SettingsTabView(includeTerritories: true, onIncludeTerritories: (_) {}, onBulkAdd: () {}, onCredits: () {}, onDeleteAll: () {}, onSignIn: () {}),
);

Future<void> _shot(WidgetTester t, String name, Widget home, {double scale = 1, Future<void> Function(BuildContext c)? then}) async {
  t.view.devicePixelRatio = 2.6;
  t.view.physicalSize = const Size(1071.2, 2379);
  addTearDown(t.view.reset);
  await t.pumpWidget(RepaintBoundary(
    key: _key,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      // Above the Navigator: sheets and dialogs get the same text scale and insets.
      builder: (c, w) => MediaQuery(
        data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale), padding: const EdgeInsets.only(top: 40, bottom: 24)),
        child: w!,
      ),
      home: home,
    ),
  ));
  await t.pumpAndSettle();
  if (then != null) {
    await then(t.element(find.byWidget(home)));
    await t.pumpAndSettle();
  }
  expect(t.takeException(), isNull);
  final b = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await b.toImage(pixelRatio: t.view.devicePixelRatio);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('.shots/t11_$name.png')
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  });
}

Future<void> Function(BuildContext) _signIn({SignInAction? busy, String? error}) => (c) async {
      // Not awaited: the sheet stays open for the shot.
      showSignInSheet<void>(c, builder: (_) => SignInView(busy: busy, errorText: error, onGoogle: () {}, onEmailSignIn: (_, _) {}, onEmailSignUp: (_, _) {}));
    };

final _signedIn = SettingsTabView(
  includeTerritories: true,
  onIncludeTerritories: (_) {},
  onBulkAdd: () {},
  onCredits: () {},
  onDeleteAll: () {},
  accountEmail: 'ana.traveller@example.com',
  syncStatus: SyncStatus.error,
  onSignOut: () {},
);

void main() {
  setUpAll(loadAppFont);
  final skip = !_shots;
  for (final (sfx, scale) in [('', 1.0), ('_200', 2.0)]) {
    testWidgets('shots: settings signed out$sfx', (t) => _shot(t, 'settings_out$sfx', _shell(tab: 4), scale: scale), skip: skip);
    testWidgets('shots: settings signed in$sfx', (t) => _shot(t, 'settings_in$sfx', _shell(tab: 4, settings: _signedIn), scale: scale), skip: skip);
    testWidgets('shots: sign in$sfx', (t) => _shot(t, 'sign_in$sfx', _shell(tab: 4), scale: scale, then: _signIn()), skip: skip);
    testWidgets('shots: sign in error$sfx',
        (t) => _shot(t, 'sign_in_error$sfx', _shell(tab: 4), scale: scale, then: _signIn(error: AuthErrorText.wrongCredentials)), skip: skip);
    testWidgets('shots: sign out dialog$sfx', (t) => _shot(t, 'sign_out$sfx', _shell(tab: 4, settings: _signedIn), scale: scale, then: (c) async {
      confirmSignOut(c, unsynced: 3);
    }), skip: skip);
    testWidgets('shots: owner dialog$sfx', (t) => _shot(t, 'owner$sfx', _shell(tab: 4), scale: scale, then: (c) async {
      askOwnerMismatch(c);
    }), skip: skip);
    testWidgets('shots: banner$sfx',
        (t) => _shot(t, 'banner$sfx', _shell(banner: BackupBanner(entries: 10, onNotNow: () {}, onBackUp: () {})), scale: scale), skip: skip);
  }
}
