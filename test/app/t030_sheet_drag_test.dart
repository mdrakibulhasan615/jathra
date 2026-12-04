// T-030: country sheet drag (no X), snap back, drag / fling / map-tap close, Back, TalkBack dismiss, reduce motion.
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/app/app_scope.dart';
import 'package:summit_tracker/app/bootstrap.dart';
import 'package:summit_tracker/app/map/country_sheet.dart';
import 'package:summit_tracker/app/map/map_session.dart';
import 'package:summit_tracker/app/map/map_style_sheet.dart';
import 'package:summit_tracker/app/map/map_tab.dart';
import 'package:summit_tracker/app/settings/credits_sheet.dart';
import 'package:summit_tracker/app/settings/settings_service.dart';
import 'package:summit_tracker/data/data.dart';
import 'package:summit_tracker/design/design.dart';

import 'fakes.dart';
import 'helpers.dart' show app, loadAppFont;

final _sheet = find.byType(GlassSheet);
final _header = find.text('Malaysia');
const _above = Offset(180, 12); // map above the sheet (sheet top >= 24)

/// 360 x 640 phone. Opens the Malaysia sheet and returns its rest top.
Future<double> _open(WidgetTester t, {bool reduce = false}) async {
  t.view.physicalSize = const Size(360, 640);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  if (reduce) {
    t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
  }
  // Small opener at the bottom: taps that pass the sheet must not hit it.
  await t.pumpWidget(app(Align(alignment: Alignment.bottomCenter, child: Builder(
    builder: (c) => TextButton(
      onPressed: () => showCountrySheet(c,
          iso3: 'MYS', name: 'Malaysia', status: PlaceStatus.been, onStatus: (_) {}, onClear: () {}, onDetails: ({year, visits, notes}) {}),
      child: const Text('open'),
    ),
  ))));
  await t.tap(find.text('open'));
  await t.pumpAndSettle();
  return t.getRect(_sheet).top;
}

double _top(WidgetTester t) => t.getRect(_sheet).top;

void main() {
  setUpAll(loadAppFont);

  test('rules: threshold min(1/3 screen, 1/2 sheet), fling 700, upward fling cancels; band is capped', () {
    bool c(double o, double v) => SheetMotion.closes(offset: o, velocity: v, screen: 900, sheet: 400);
    expect(c(199, 0), isFalse);
    expect(c(200, 0), isTrue); // 1/2 sheet < 1/3 screen
    expect(SheetMotion.closes(offset: 299, velocity: 0, screen: 900, sheet: 1000), isFalse);
    expect(SheetMotion.closes(offset: 300, velocity: 0, screen: 900, sheet: 1000), isTrue); // 1/3 screen
    expect(c(10, 700), isTrue);
    expect(c(300, -700), isFalse);
    expect(SheetMotion.band(-10000), greaterThan(-SheetMotion.bandLimit));
    for (final y in [-30.0, -10.0, 0.0, 50.0]) {
      expect(SheetMotion.band(SheetMotion.unband(y)), closeTo(y, 1e-6));
    }
  });

  testWidgets('no X; header is a 48+ dp drag zone; drag below threshold snaps back', (t) async {
    final rest = await _open(t);
    expect(find.bySemanticsLabel('Close Malaysia'), findsNothing);
    final g = await t.startGesture(t.getCenter(_header));
    await g.moveBy(const Offset(0, 40));
    await g.moveBy(const Offset(0, 40));
    await t.pump();
    expect(_top(t), closeTo(rest + 80, 0.5), reason: '1:1 under the finger');
    await g.up();
    await t.pump();
    await t.pump(const Duration(milliseconds: 60));
    final mid = _top(t);
    expect(mid, inExclusiveRange(rest, rest + 80));
    await t.pumpAndSettle();
    expect(_top(t), closeTo(rest, 0.01));
    expect(_sheet, findsOneWidget);
  });

  testWidgets('drag up: rubber band, max 32 dp, then back', (t) async {
    final rest = await _open(t);
    final g = await t.startGesture(t.getCenter(_header));
    await g.moveBy(const Offset(0, -300));
    await t.pump();
    expect(_top(t), inExclusiveRange(rest - SheetMotion.bandLimit, rest - 10));
    await g.up();
    await t.pumpAndSettle();
    expect(_top(t), closeTo(rest, 0.01));
  });

  testWidgets('drag past threshold closes with a slide down', (t) async {
    await _open(t);
    final g = await t.startGesture(t.getCenter(_header));
    for (var i = 0; i < 10; i++) {
      await g.moveBy(const Offset(0, 30), timeStamp: Duration(milliseconds: 100 * i)); // slow: no fling
    }
    await g.up(timeStamp: const Duration(milliseconds: 2000));
    await t.pump();
    final a = _top(t);
    await t.pump(const Duration(milliseconds: 50));
    expect(_top(t), greaterThan(a), reason: 'slides down');
    await t.pumpAndSettle();
    expect(_sheet, findsNothing);
  });

  testWidgets('fling down closes; upward fling cancels a close', (t) async {
    await _open(t);
    await t.fling(_header, const Offset(0, 60), 1500);
    await t.pumpAndSettle();
    expect(_sheet, findsNothing);

    final rest = await _open(t);
    final g = await t.startGesture(t.getCenter(_header));
    var ms = 0;
    for (var i = 0; i < 10; i++) {
      await g.moveBy(const Offset(0, 30), timeStamp: Duration(milliseconds: ms += 100));
    }
    ms += 200; // pause: the fast up move alone sets the speed
    for (var i = 0; i < 4; i++) {
      await g.moveBy(const Offset(0, -20), timeStamp: Duration(milliseconds: ms += 8));
    }
    await g.up(timeStamp: Duration(milliseconds: ms));
    await t.pumpAndSettle();
    expect(_sheet, findsOneWidget);
    expect(_top(t), closeTo(rest, 0.01));
  });

  testWidgets('a drag catches the sheet mid snap-back (no jump)', (t) async {
    final rest = await _open(t);
    final g = await t.startGesture(t.getCenter(_header));
    await g.moveBy(const Offset(0, 100));
    await g.up();
    await t.pump();
    await t.pump(const Duration(milliseconds: 40));
    final caught = _top(t);
    expect(caught, inExclusiveRange(rest + 1, rest + 100));
    final g2 = await t.startGesture(t.getCenter(_header));
    await g2.moveBy(const Offset(0, 1));
    await t.pump(const Duration(milliseconds: 100));
    expect(_top(t), closeTo(caught + 1, 0.5), reason: 'the spring stopped; the finger holds it');
    await g2.up();
    await t.pumpAndSettle();
  });

  testWidgets('map tap closes; pan and pinch above do not', (t) async {
    await _open(t);
    await t.dragFrom(_above, const Offset(120, 200));
    await t.pumpAndSettle();
    expect(_sheet, findsOneWidget, reason: 'pan');
    final a = await t.startGesture(_above);
    final b = await t.startGesture(_above + const Offset(60, 0), pointer: 7);
    await a.up();
    await b.up();
    await t.pumpAndSettle();
    expect(_sheet, findsOneWidget, reason: 'two fingers');
    await t.tapAt(_above);
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    expect(_top(t), greaterThan(30), reason: 'slides down');
    await t.pumpAndSettle();
    expect(_sheet, findsNothing);
  });

  testWidgets('Back closes; TalkBack dismiss action closes', (t) async {
    await _open(t);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(_sheet, findsNothing);

    final h = t.ensureSemantics();
    await _open(t);
    final node = t.getSemantics(_sheet);
    expect(node.getSemanticsData().hasAction(SemanticsAction.dismiss), isTrue);
    node.owner!.performAction(node.id, SemanticsAction.dismiss);
    await t.pumpAndSettle();
    expect(_sheet, findsNothing);
    h.dispose();
  });

  testWidgets('reduce motion: no slide; snap back at once; drag close fades out in place', (t) async {
    final rest = await _open(t, reduce: true);
    final g = await t.startGesture(t.getCenter(_header));
    await g.moveBy(const Offset(0, 60));
    await g.up();
    await t.pump();
    expect(_top(t), closeTo(rest, 0.01));
    final f = await t.startGesture(t.getCenter(_header));
    for (var i = 1; i <= 4; i++) {
      await f.moveBy(const Offset(0, 15), timeStamp: Duration(milliseconds: 8 * i));
    }
    await f.up(timeStamp: const Duration(milliseconds: 32));
    await t.pump();
    await t.pump(const Duration(milliseconds: 60));
    expect(_top(t), closeTo(rest + 60, 0.5), reason: 'no slide: the glass fades where it is');
    await t.pumpAndSettle();
    expect(_sheet, findsNothing);
  });

  testWidgets('Credits sheet: no pass-through; a tap above closes it and does not reach the page', (t) async {
    t.view.physicalSize = const Size(360, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    var pageTaps = 0;
    await t.pumpWidget(app(Builder(
      // Full-screen page button, as a Settings row would be under the sheet.
      builder: (c) => TextButton(onPressed: () => pageTaps++, onLongPress: () => showCreditsSheet(c), child: const Text('page')),
    )));
    await t.longPress(find.text('page'));
    await t.pumpAndSettle();
    expect(_sheet, findsOneWidget);
    await t.tapAt(const Offset(180, 10));
    await t.pumpAndSettle();
    expect(_sheet, findsNothing);
    expect(pageTaps, 0);
  });

  Future<(FakeProbe, AppDb)> pumpMapTab(WidgetTester t) async {
    final flat = FakeProbe();
    final db = AppDb.memory();
    final session = MapSession(flatFactory: () => flat, globeFactory: FakeProbe.new, knownIds: {'MYS', 'JPN'});
    addTearDown(session.dispose);
    await t.pumpWidget(MaterialApp(
      theme: buildTheme(),
      home: Scaffold(
        body: AppScope(
          services: AppServices(
            db: db,
            repo: FakeRepo(),
            guest: GuestService(db),
            settings: SettingsService(db),
            countryNames: {'MYS': 'Malaysia', 'JPN': 'Japan'},
          ),
          child: MapTab(session: session),
        ),
      ),
    ));
    return (flat, db);
  }

  testWidgets('MapTab: the map tap that closes the Map style sheet does not open a country', (t) async {
    final (flat, db) = await pumpMapTab(t);
    await t.tap(find.bySemanticsLabel(RegExp('^Map style, ')));
    await t.pumpAndSettle();
    expect(find.text(MapStyleList.title), findsOneWidget);
    await t.tapAt(_above);
    flat.taps.add('JPN'); // the native map reports the same tap
    await t.pumpAndSettle();
    expect(find.text(MapStyleList.title), findsNothing);
    expect(_sheet, findsNothing);
    await t.pumpWidget(const SizedBox());
    await db.close();
  });

  testWidgets('MapTab: the map tap that closes the sheet does not open another country', (t) async {
    final (flat, db) = await pumpMapTab(t);
    flat.taps.add('MYS');
    await t.pumpAndSettle();
    expect(find.byKey(const Key('country-sheet-MYS')), findsOneWidget);
    await t.tapAt(_above);
    flat.taps.add('JPN'); // the native map reports the same tap
    await t.pumpAndSettle();
    expect(_sheet, findsNothing);
    await t.pumpWidget(const SizedBox());
    await db.close();
  });
}
