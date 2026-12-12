// T-023 views: glass shell (pill, dim, map lock off tab 0), map buttons, pattern tiles, MapFill.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/app/map/hatch_tile.dart';
import 'package:summit_tracker/app/map/map_session.dart' show MapLook;
import 'package:summit_tracker/app/map/map_tab_view.dart';
import 'package:summit_tracker/app/shell.dart';
import 'package:summit_tracker/design/design.dart';

import 'helpers.dart' show expectTargets, loadAppFont;

Widget _app(Widget home, {double scale = 1, bool reduce = false}) => MaterialApp(
  theme: buildTheme(),
  builder: (c, w) => MediaQuery(
    data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale), disableAnimations: reduce),
    child: w!,
  ),
  home: home,
);

void _phone(WidgetTester t) {
  t.view.physicalSize = const Size(360, 640);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

Color _dim(WidgetTester t) => t.widget<ColoredBox>(find.byKey(const Key('shell-dim'))).color;

Widget _shell() => Shell(
  mapTab: Builder(builder: (_) => TextButton(onPressed: () {}, child: const Text('map body'))),
  mountainsTab: const SizedBox(),
  statsTab: const Text('stats body'),
  settingsTab: const Text('settings body'),
);

Future<void> _tab(WidgetTester t, String label) =>
    t.tap(find.descendant(of: find.byType(BottomPill), matching: find.text(label)));

void main() {
  setUpAll(loadAppFont);

  testWidgets('shell: pill switches tabs, map dims and locks off tab 0', (t) async {
    _phone(t);
    await t.pumpWidget(_app(_shell()));
    expect(_dim(t).a, 0);
    expect(find.text('stats body'), findsNothing);
    final absorb = find.ancestor(of: find.text('map body'), matching: find.byType(AbsorbPointer)).first;
    expect(t.widget<AbsorbPointer>(absorb).absorbing, isFalse);

    await _tab(t, 'Stats');
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    final mid = _dim(t).a;
    expect(mid, inExclusiveRange(0, .5)); // 200 ms tween, half way
    await t.pumpAndSettle();
    expect(_dim(t), Shell.dim);
    expect(find.text('stats body'), findsOneWidget);
    expect(find.text('map body'), findsOneWidget); // the map stays built and live behind
    expect(t.widget<AbsorbPointer>(absorb).absorbing, isTrue);
    final hide = find.ancestor(of: find.text('map body'), matching: find.byType(ExcludeSemantics)).first;
    expect(t.widget<ExcludeSemantics>(hide).excluding, isTrue);

    await _tab(t, 'Map');
    await t.pumpAndSettle();
    expect(_dim(t).a, 0);
    expect(t.widget<AbsorbPointer>(absorb).absorbing, isFalse);
  });

  testWidgets('shell: reduce motion dims at once', (t) async {
    _phone(t);
    await t.pumpWidget(_app(_shell(), reduce: true));
    await _tab(t, 'Settings');
    await t.pump();
    await t.pump();
    expect(_dim(t), Shell.dim);
    expect(find.text('settings body'), findsOneWidget);
  });

  testWidgets('shell: tab labels for TalkBack, 48 dp targets, 200% text', (t) async {
    _phone(t);
    await t.pumpWidget(_app(_shell(), scale: 2));
    expect(t.takeException(), isNull);
    expect(find.bySemanticsLabel('Map, tab 1 of 5'), findsOneWidget);
    expect(find.bySemanticsLabel('Settings, tab 5 of 5'), findsOneWidget);
    await expectTargets(t);
  });

  group('map tab view', () {
    late List<String> calls;
    Future<void> pump(WidgetTester t, {double scale = 1, bool zoom = true}) async {
      _phone(t);
      calls = [];
      await t.pumpWidget(_app(
        Scaffold(
          body: MapTabView(
            mapSlot: const ColoredBox(color: Palette.mapLand),
            look: ValueNotifier(MapLook.flat),
            onMapChoice: () => calls.add('choice'),
            onSearch: () => calls.add('search'),
            onZoomIn: zoom ? () => calls.add('in') : null,
            onZoomOut: zoom ? () => calls.add('out') : null,
            error: ValueNotifier<String?>('Map failed to load. Check the connection and try again.'),
          ),
        ),
        scale: scale,
      ));
    }

    testWidgets('buttons call back; locate is disabled', (t) async {
      await pump(t);
      for (final l in ['Search countries', 'Map style, flat map', 'Zoom in', 'Zoom out']) {
        await t.tap(find.bySemanticsLabel(l));
      }
      await t.tap(find.bySemanticsLabel('Locate, not available yet'));
      expect(calls, ['search', 'choice', 'in', 'out']);
      final h = t.ensureSemantics();
      expect(t.getSemantics(find.bySemanticsLabel('Locate, not available yet')), isSemantics(isButton: true, isEnabled: false));
      h.dispose();
      final icon = t.widget<Icon>(find.byIcon(Ph.crosshair));
      expect(icon.color, Palette.inkDisabled);
    });

    testWidgets('48 dp targets, legend label, column right of the banners', (t) async {
      await pump(t);
      await expectTargets(t);
      expect(find.bySemanticsLabel(RegExp('^Map legend')), findsOneWidget);
      final banner = t.getRect(find.byType(GlassBanner));
      final column = t.getRect(find.bySemanticsLabel('Zoom out'));
      expect(banner.right, lessThanOrEqualTo(column.left - Gap.x3 + 0.01));
      expect(column.right, closeTo(360 - Gap.edge, 0.01));
      // Column bottom: 16 dp + 24 dp attribution strip above the pill top.
      final ctx = t.element(find.byType(MapTabView));
      expect(640 - column.bottom, closeTo(MapTabView.controlsBottom(ctx), 0.01));
      expect(banner.bottom, closeTo(column.bottom, 0.01));
    });

    testWidgets('zoom off: halves show disabled', (t) async {
      await pump(t, zoom: false);
      expect(t.widget<Icon>(find.byIcon(Ph.plus)).color, Palette.inkDisabled);
    });

    testWidgets('200% text: no overflow', (t) async {
      await pump(t, scale: 2);
      expect(t.takeException(), isNull);
    });
  });

  test('MapFill: zoom order and tints', () {
    expect(MapFill.zSolid, lessThan(MapFill.zLarge));
    expect(MapFill.zSolid + 1, lessThanOrEqualTo(MapFill.zLarge));
    expect(MapFill.tintLow, greaterThan(MapFill.tintHighBeen));
    expect(MapFill.tintHigh(StatusKind.been), greaterThan(MapFill.tintHigh(StatusKind.lived)));
    expect(MapFill.tintHigh(StatusKind.wishlist), MapFill.tintHighPattern);
    expect(MapFill.tileSmall, lessThan(MapFill.tileLarge));
  });

  testWidgets('pattern tiles: size, colour, no pattern for Been', (t) async {
    await t.runAsync(() async {
      for (final k in [StatusKind.lived, StatusKind.wishlist]) {
        for (final px in [42, 63]) {
          final img = await buildPatternTile(k, px);
          expect([img.width, img.height], [px, px]);
          final data = (await img.toByteData())!;
          var painted = 0;
          for (var i = 3; i < data.lengthInBytes; i += 4) {
            if (data.getUint8(i) > 0) painted++;
          }
          // Transparent tile with a sparse pattern: some pixels, never all.
          expect(painted, inExclusiveRange(px, px * px ~/ 2), reason: '$k $px');
          img.dispose();
        }
      }
    });
    expect(() => buildPatternTile(StatusKind.been, 32), throwsArgumentError);
  });
}
