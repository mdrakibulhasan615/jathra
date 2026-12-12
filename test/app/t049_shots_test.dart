// T-049 off-device screenshots of the compare screen at 360 dp (the map is a stand-in).
// Run: flutter test test/app/t049_shots_test.dart --dart-define=SHOTS=true
// Output: .shots/t49_*.png
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/app/friends/friend_compare_view.dart';
import 'package:summit_tracker/data/data.dart';
import 'package:summit_tracker/design/design.dart';
import 'package:summit_tracker/social/friends_remote.dart';

import 'fakes.dart';
import 'helpers.dart';

const _shots = bool.fromEnvironment('SHOTS');
final _key = GlobalKey();

Future<void> _shot(WidgetTester t, String name, FriendProfile them, {double scale = 1, Size size = const Size(360, 780)}) async {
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
      home: FriendCompareView(
        name: '@aina_hikes',
        them: them,
        mine: const CompareMine(
          countries: {'MYS': PlaceStatus.lived, 'JPN': PlaceStatus.been, 'THA': PlaceStatus.been},
          summits: ['a', 'x'],
          wishlist: ['b'],
        ),
        peaks: const {
          'a': Peak(id: 'a', name: 'Kinabalu', height: 4095, lat: 0, lon: 0),
          'b': Peak(id: 'b', name: 'Fuji', height: 3776, lat: 0, lon: 0),
          'x': Peak(id: 'x', name: 'Tahan', height: 2187, lat: 0, lon: 0),
          'y': Peak(id: 'y', name: 'Annapurna South', height: 7219, lat: 0, lon: 0),
        },
        countryNames: const {'MYS': 'Malaysia', 'JPN': 'Japan', 'THA': 'Thailand', 'NPL': 'Nepal'},
        mapFactory: FakeProbe.new,
      ),
    ),
  ));
  await t.pumpAndSettle();
  expect(t.takeException(), isNull);
  final b = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await b.toImage(pixelRatio: 1.5);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('.shots/t49_$name.png')
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  });
  await t.pumpWidget(const SizedBox());
}

void main() {
  setUpAll(loadAppFont);

  testWidgets('compare: shared', (t) => _shot(t, 'both', const FriendProfile(
        countries: {'JPN': PlaceStatus.been, 'NPL': PlaceStatus.been},
        summits: ['x', 'y'],
        wishlist: ['b'],
      )), skip: !_shots);
  testWidgets('compare: all cards (tall)', (t) => _shot(t, 'tall', const FriendProfile(
        countries: {'JPN': PlaceStatus.been, 'NPL': PlaceStatus.been},
        summits: ['x', 'y'],
        wishlist: ['b'],
      ), size: const Size(360, 1400)), skip: !_shots);
  testWidgets('compare: hidden, large text', (t) => _shot(t, 'hidden', const FriendProfile(), scale: 1.3), skip: !_shots);
  testWidgets('compare: landscape', (t) => _shot(t, 'wide', const FriendProfile(countries: {}), size: const Size(780, 360)), skip: !_shots);
}
