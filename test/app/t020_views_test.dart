import 'dart:io';

import 'package:flutter/services.dart' show ByteData, FontLoader;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/app/map/map_tab_view.dart';
import 'package:summit_tracker/app/search/country_search.dart' show CountryHit;
import 'package:summit_tracker/app/search/country_search_page.dart';
import 'package:summit_tracker/app/settings/credits_sheet.dart';
import 'package:summit_tracker/app/settings/settings_tab_view.dart';
import 'package:summit_tracker/app/stats/stats_tab_view.dart';
import 'package:summit_tracker/design/design.dart';

/// Same wiring as MainApp (ShatterTransition is needed by ThemeSwitch). Reduce motion on.
Widget app(Widget home, {double scale = 1, ThemeController? theme}) {
  final c = theme ?? ThemeController();
  return ListenableBuilder(
    listenable: c,
    builder: (_, _) => MaterialApp(
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: c.mode,
      themeAnimationDuration: Duration.zero,
      builder: (ctx, w) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(textScaler: TextScaler.linear(scale)),
        child: ShatterTransition(mode: c.mode, onModeChanged: c.setMode, child: w!),
      ),
      home: home,
    ),
  );
}

void small(WidgetTester t) {
  t.view.physicalSize = const Size(360, 640);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  t.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

/// Scrolls the whole page so every row is laid out, then checks no overflow.
Future<void> scrollAll(WidgetTester t) async {
  await t.drag(find.byType(SingleChildScrollView).first, const Offset(0, -4000));
  await t.pump();
  expect(t.takeException(), isNull);
}

/// Every tap target is at least 48 x 48 (Flutter's Android guideline check).
Future<void> expectTargets(WidgetTester t) async {
  final h = t.ensureSemantics();
  await expectLater(t, meetsGuideline(androidTapTargetGuideline));
  h.dispose();
}

const _names = {'MYS': 'Malaysia', 'MLI': 'Mali', 'MLT': 'Malta', 'MWI': 'Malawi'};

List<CountryHit> fakeSearch(String q) => [
  for (final e in _names.entries)
    if (e.value.toLowerCase().contains(q.toLowerCase())) (iso3: e.key, name: e.value),
];

void main() {
  setUpAll(() async {
    final f = FontLoader('Inter');
    for (final n in ['Regular', 'Medium', 'SemiBold']) {
      f.addFont(Future.value(ByteData.sublistView(File('fonts/Inter-$n.ttf').readAsBytesSync())));
    }
    await f.load();
  });

  group('search page', () {
    Future<List<String?>> open(WidgetTester t, {double scale = 1}) async {
      small(t);
      final out = <String?>[];
      await t.pumpWidget(
        app(
          Builder(
            builder: (c) => TextButton(
              onPressed: () async => out.add(await pushCountrySearch(c, search: fakeSearch)),
              child: const Text('open'),
            ),
          ),
          scale: scale,
        ),
      );
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      return out;
    }

    testWidgets('empty query: hint, no rows', (t) async {
      await open(t);
      expect(find.text('Type a country name.'), findsOneWidget);
      expect(find.byKey(const Key('search-hit-MYS')), findsNothing);
    });

    testWidgets('type, tap a row: pops with iso3 once', (t) async {
      final out = await open(t);
      await t.enterText(find.byType(TextField), 'Mal');
      await t.pump();
      expect(find.text('4 countries'), findsOneWidget);
      await t.tap(find.byKey(const Key('search-hit-MYS')));
      await t.pumpAndSettle();
      expect(out, ['MYS']);
      expect(find.text('open'), findsOneWidget); // the screen under the page stays
    });

    testWidgets('no result: empty state', (t) async {
      await open(t);
      await t.enterText(find.byType(TextField), 'Atlantis');
      await t.pump();
      expect(find.text('No country found'), findsOneWidget);
    });

    testWidgets('360x640, 200% text: no overflow, 48 dp targets, labels', (t) async {
      await open(t, scale: 2);
      await t.enterText(find.byType(TextField), 'Mal');
      await t.pump();
      await scrollAll(t);
      expect(find.bySemanticsLabel('Malaysia'), findsOneWidget);
      await expectTargets(t);
    });
  });

  group('stats view', () {
    testWidgets('values and placeholders', (t) async {
      small(t);
      await t.pumpWidget(
        app(const StatsTabView(countries: '12 of 197', percent: '6%', continents: '3 of 6', includeTerritories: false)),
      );
      expect(find.text('12 of 197'), findsOneWidget);
      expect(find.text('6%'), findsOneWidget);
      expect(find.textContaining('Territories: off'), findsOneWidget);
      await t.pumpWidget(app(const StatsTabView(includeTerritories: true)));
      expect(find.text('–'), findsNWidgets(3));
      expect(find.bySemanticsLabel('Countries: not known yet'), findsOneWidget);
      expect(find.textContaining('Territories: on'), findsOneWidget);
    });

    testWidgets('360x640, 200% text, error: no overflow', (t) async {
      small(t);
      await t.pumpWidget(
        app(
          const StatsTabView(
            countries: '197 of 197',
            percent: '100%',
            continents: '6 of 6',
            includeTerritories: true,
            error: 'Stats are not available. Try again later.',
          ),
          scale: 2,
        ),
      );
      await scrollAll(t);
      expect(find.bySemanticsLabel('Countries: 197 of 197'), findsOneWidget);
    });
  });

  group('settings view', () {
    Future<List<String>> pump(WidgetTester t, {double scale = 1, bool deleting = false}) async {
      small(t);
      final calls = <String>[];
      await t.pumpWidget(
        app(
          StatefulBuilder(
            builder: (c, set) => SettingsTabView(
              includeTerritories: calls.contains('on'),
              onIncludeTerritories: (v) => set(() => calls.add(v ? 'on' : 'off')),
              onCredits: () => calls.add('credits'),
              onDeleteAll: () => calls.add('delete'),
              deleting: deleting,
            ),
          ),
          scale: scale,
        ),
      );
      return calls;
    }

    testWidgets('switch, credits, delete callbacks', (t) async {
      final calls = await pump(t);
      await t.tap(find.byKey(const Key('territories-switch')));
      await t.pump();
      await t.ensureVisible(find.text('Credits and map info'));
      await t.tap(find.text('Credits and map info'));
      await t.ensureVisible(find.byKey(const Key('delete-all')));
      await t.tap(find.byKey(const Key('delete-all')));
      expect(calls, ['on', 'credits', 'delete']);
      expect(find.byType(ThemeSwitch), findsOneWidget);
    });

    testWidgets('deleting: button ignores taps', (t) async {
      final calls = await pump(t, deleting: true);
      await t.ensureVisible(find.byKey(const Key('delete-all')));
      await t.tap(find.byKey(const Key('delete-all')));
      expect(calls, isEmpty);
    });

    testWidgets('labels on the switch and the destructive button', (t) async {
      await pump(t);
      final h = t.ensureSemantics();
      expect(
        t.getSemantics(find.byKey(const Key('territories-switch'))),
        isSemantics(
          label: 'Include territories',
          hint: 'Count places such as Northern Cyprus or Somaliland in the total. '
              'Antarctica never counts.',
          hasToggledState: true,
          isToggled: false,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      await t.tap(find.byKey(const Key('territories-switch')));
      await t.pump();
      expect(
        t.getSemantics(find.byKey(const Key('territories-switch'))),
        isSemantics(label: 'Include territories', isToggled: true),
      );
      expect(find.bySemanticsLabel('Delete all my data'), findsOneWidget);
      h.dispose();
    });

    testWidgets('360x640, 200% text: no overflow, 48 dp targets', (t) async {
      await pump(t, scale: 2);
      await scrollAll(t);
      await expectTargets(t);
    });

    testWidgets('ThemeSwitch in settings changes the theme', (t) async {
      small(t);
      final theme = ThemeController()..setMode(ThemeMode.light);
      addTearDown(theme.dispose);
      await t.pumpWidget(
        app(
          SettingsTabView(includeTerritories: false, onIncludeTerritories: (_) {}, onCredits: () {}, onDeleteAll: () {}),
          theme: theme,
        ),
      );
      await t.tap(find.text('Dark').first);
      await t.pumpAndSettle();
      expect(theme.mode, ThemeMode.dark);
    });
  });

  group('delete-all dialog', () {
    Future<List<bool>> open(WidgetTester t, {double scale = 1}) async {
      small(t);
      final out = <bool>[];
      await t.pumpWidget(
        app(
          Builder(
            builder: (c) => TextButton(
              onPressed: () async => out.add(await confirmDeleteAll(c)),
              child: const Text('open'),
            ),
          ),
          scale: scale,
        ),
      );
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      return out;
    }

    testWidgets('Cancel gives false, Delete all gives true', (t) async {
      final out = await open(t);
      expect(find.textContaining('cannot be undone'), findsOneWidget);
      await t.tap(find.text('Cancel'));
      await t.pumpAndSettle();
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('delete-all-confirm')));
      await t.pumpAndSettle();
      expect(out, [false, true]);
    });

    testWidgets('Cancel has the first focus; dismiss gives false', (t) async {
      final out = await open(t);
      final focused = FocusManager.instance.primaryFocus?.context;
      expect(focused, isNotNull);
      expect(find.ancestor(of: find.byWidget(focused!.widget), matching: find.widgetWithText(AppButton, 'Cancel')), findsOneWidget);
      await t.tapAt(const Offset(5, 5)); // barrier
      await t.pumpAndSettle();
      expect(out, [false]);
    });

    testWidgets('360x640, 200% text: no overflow, labelled confirm', (t) async {
      await open(t, scale: 2);
      expect(t.takeException(), isNull);
      expect(find.bySemanticsLabel('Delete all'), findsOneWidget);
      await expectTargets(t);
    });
  });

  testWidgets('credits sheet shows credits and map info at 200% text', (t) async {
    small(t);
    await t.pumpWidget(
      app(
        Builder(
          builder: (c) => TextButton(onPressed: () => showCreditsSheet(c), child: const Text('open')),
        ),
        scale: 2,
      ),
    );
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    expect(find.text('Country shapes: Natural Earth (public domain).'), findsOneWidget);
    expect(find.textContaining('MapLibre'), findsOneWidget);
    // Each SOURCES.json credit is its own Text (gap between them), not one joined block.
    expect(find.textContaining('Malaysia districts'), findsOneWidget);
    expect(find.textContaining('Brunei rough areas'), findsOneWidget);
    expect(find.textContaining(RegExp('Malaysia districts.*Brunei', dotAll: true)), findsNothing);
    await scrollAll(t);
  });

  testWidgets('map view: search button has a label and calls back', (t) async {
    small(t);
    var n = 0;
    await t.pumpWidget(
      app(
        Scaffold(
          body: MapTabView(
            mapSlot: const ColoredBox(color: Colors.grey),
            globe: ValueNotifier(false),
            onToggleGlobe: () {},
            onSearch: () => n++,
          ),
        ),
        scale: 2,
      ),
    );
    expect(t.takeException(), isNull);
    await t.tap(find.bySemanticsLabel('Search countries'));
    expect(n, 1);
    await expectTargets(t);
  });
}
