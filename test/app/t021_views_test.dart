import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/services.dart' show ByteData, FontLoader;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/app/backup/backup_banner.dart';
import 'package:summit_tracker/app/map/map_tab_view.dart';
import 'package:summit_tracker/app/quick_pick/quick_pick_page.dart';
import 'package:summit_tracker/app/share/share_card.dart';
import 'package:summit_tracker/app/share/share_page.dart';
import 'package:summit_tracker/app/stats/stats_tab_view.dart';
import 'package:summit_tracker/data/place_status.dart';
import 'package:summit_tracker/data/stats.dart';
import 'package:summit_tracker/data/world_shapes.dart';
import 'package:summit_tracker/design/design.dart' show ThemeController;

import 't020_views_test.dart' show app, small, expectTargets;

const List<QuickPickSection> sampleSections = [
  (continent: 'Africa', rows: [(iso3: 'EGY', name: 'Egypt'), (iso3: 'KEN', name: 'Kenya'), (iso3: 'MAR', name: 'Morocco')]),
  (
    continent: 'Asia',
    rows: [
      (iso3: 'IDN', name: 'Indonesia'),
      (iso3: 'JPN', name: 'Japan'),
      (iso3: 'MYS', name: 'Malaysia'),
      (iso3: 'SGP', name: 'Singapore'),
      (iso3: 'THA', name: 'Thailand'),
    ],
  ),
  (
    continent: 'Europe',
    rows: [(iso3: 'FRA', name: 'France'), (iso3: 'ISL', name: 'Iceland'), (iso3: 'ITA', name: 'Italy')],
  ),
];

const sampleExisting = {'MYS': PlaceStatus.lived, 'ISL': PlaceStatus.wishlist, 'JPN': PlaceStatus.been};

const sampleText = StatsText(countries: '12 of 197', percent: '6%', continents: '4 of 6');

Int32List _box(int x0, int y0, int x1, int y1) => Int32List.fromList([x0, y0, x1, y0, x1, y1, x0, y1]);

/// Hand-made blocks, one per status, plus a ring with a hole.
final WorldShapes handShapes = {
  'AAA': [_box(-1200, 500, -700, 200)],
  'BBB': [_box(-200, 600, 300, 300), _box(-100, 500, 100, 400)], // hole
  'CCC': [_box(600, 400, 1200, 0)],
  'DDD': [_box(1300, -200, 1600, -400)],
  'EEE': [],
};

const handStatuses = {'AAA': PlaceStatus.been, 'BBB': PlaceStatus.lived, 'CCC': PlaceStatus.wishlist};

Widget quickPick({
  Set<String> picked = const {},
  ValueChanged<String>? onToggle,
  VoidCallback? onSkip,
  VoidCallback? onDone,
  bool busy = false,
}) => QuickPickView(
  sections: sampleSections,
  existing: sampleExisting,
  picked: picked,
  onToggle: onToggle ?? (_) {},
  onSkip: onSkip ?? () {},
  onDone: onDone ?? () {},
  busy: busy,
);

Widget mapWithBanner(VoidCallback onNotNow) => MapTabView(
  mapSlot: const ColoredBox(color: Color(0xFFB8C4D0)),
  globe: ValueNotifier(false),
  onToggleGlobe: () {},
  onSearch: () {},
  banner: BackupBanner(entries: 10, onNotNow: onNotNow),
);

Widget shareView({ShareCard? card, String? error, bool busy = false, VoidCallback? onShare}) => ShareView(
  captureKey: GlobalKey(),
  card: card,
  error: error,
  busy: busy,
  onShare: onShare ?? () {},
);

ShareCard handCard() => ShareCard(shapes: handShapes, statuses: handStatuses, text: sampleText);

/// Scrolls a lazy list to the end in steps, so every row is built once, then checks no overflow.
Future<void> scrollLazy(WidgetTester t) async {
  for (var i = 0; i < 20; i++) {
    await t.drag(find.byType(Scrollable).first, const Offset(0, -300));
    await t.pump();
    expect(t.takeException(), isNull);
  }
}

/// Pumps [w] and one more frame (the home route builds on the second frame).
Future<void> go(WidgetTester t, Widget w) async {
  await t.pumpWidget(w);
  await t.pump();
}

void main() {
  setUpAll(() async {
    final f = FontLoader('Inter');
    for (final n in ['Regular', 'Medium', 'SemiBold']) {
      f.addFont(Future.value(ByteData.sublistView(File('fonts/Inter-$n.ttf').readAsBytesSync())));
    }
    await f.load();
  });

  group('quick pick', () {
    testWidgets('labels, count, Done off at 0, Skip works', (t) async {
      small(t);
      var skips = 0;
      await go(t, app(quickPick(onSkip: () => skips++)));
      expect(find.text('Where have you been?'), findsOneWidget);
      expect(find.text('Tick the countries you have been to.'), findsOneWidget);
      expect(find.text('Africa'), findsOneWidget);
      expect(find.text('No country ticked'), findsOneWidget);
      final h = t.ensureSemantics();
      expect(t.getSemantics(find.byKey(const Key('quick-pick-done'))), matchesSemantics(
        label: 'Add as Been', isButton: true, hasEnabledState: true, hasTapAction: false,
      ));
      h.dispose();
      await t.tap(find.byKey(const Key('quick-pick-skip')));
      expect(skips, 1);
    });

    testWidgets('a row tap toggles; Done shows the count', (t) async {
      small(t);
      final toggled = <String>[];
      var done = 0;
      await go(t, app(quickPick(picked: {'EGY', 'KEN'}, onToggle: toggled.add, onDone: () => done++)));
      expect(find.text('Add 2 as Been'), findsOneWidget);
      expect(find.text('2 countries ticked'), findsOneWidget);
      await t.tap(find.byKey(const Key('quick-pick-MAR')));
      expect(toggled, ['MAR']);
      final h = t.ensureSemantics();
      expect(t.getSemantics(find.byKey(const Key('quick-pick-EGY'))),
          matchesSemantics(label: 'Egypt', hasCheckedState: true, isChecked: true, hasEnabledState: true,
              isEnabled: true, hasTapAction: true));
      h.dispose();
      await t.tap(find.byKey(const Key('quick-pick-done')));
      expect(done, 1);
    });

    testWidgets('marked rows are locked: chip, no checkbox, no tap', (t) async {
      small(t);
      final toggled = <String>[];
      await go(t, app(quickPick(onToggle: toggled.add)));
      expect(find.byKey(const Key('quick-pick-MYS')), findsNothing);
      await t.scrollUntilVisible(find.byKey(const Key('quick-pick-locked-MYS')), 200);
      expect(find.text('Lived'), findsOneWidget);
      final h = t.ensureSemantics();
      expect(t.getSemantics(find.byKey(const Key('quick-pick-locked-MYS'))),
          matchesSemantics(label: 'Malaysia, Lived, already marked'));
      h.dispose();
      await t.tap(find.byKey(const Key('quick-pick-locked-MYS')));
      expect(toggled, isEmpty);
    });

    testWidgets('busy: rows and Skip ignore taps', (t) async {
      small(t);
      final toggled = <String>[];
      var skips = 0;
      await go(t, app(quickPick(picked: {'EGY'}, busy: true, onToggle: toggled.add, onSkip: () => skips++)));
      await t.tap(find.byKey(const Key('quick-pick-KEN')));
      await t.tap(find.byKey(const Key('quick-pick-skip')));
      expect(toggled, isEmpty);
      expect(skips, 0);
    });

    testWidgets('48 dp targets', (t) async {
      small(t);
      await go(t, app(quickPick(picked: {'EGY'})));
      await expectTargets(t);
    });

    testWidgets('no overflow at 360x640, 200% text, light and dark', (t) async {
      small(t);
      await go(t, app(quickPick(picked: {'EGY', 'KEN', 'FRA'}), scale: 2));
      await scrollLazy(t);
      await go(t, app(quickPick(picked: {'EGY'}), scale: 2, theme: ThemeController()..setMode(ThemeMode.dark)));
      await scrollLazy(t);
    });
  });

  group('back-up banner', () {
    testWidgets('text, Not now, Back up off with Coming soon', (t) async {
      small(t);
      var notNow = 0;
      await go(t, app(mapWithBanner(() => notNow++)));
      await t.pumpAndSettle();
      expect(find.text('Back up your 10 marks'), findsOneWidget);
      expect(find.text('Coming soon'), findsOneWidget);
      final h = t.ensureSemantics();
      expect(t.getSemantics(find.byKey(const Key('backup-back-up'))),
          matchesSemantics(label: 'Back up', isButton: true, hasEnabledState: true, isEnabled: false));
      h.dispose();
      await t.tap(find.byKey(const Key('backup-back-up')), warnIfMissed: false);
      await t.tap(find.byKey(const Key('backup-not-now')));
      expect(notNow, 1);
    });

    testWidgets('48 dp targets', (t) async {
      small(t);
      await go(t, app(mapWithBanner(() {})));
      await t.pumpAndSettle();
      await expectTargets(t);
    });

    testWidgets('wraps at 200% text on the map, no overflow', (t) async {
      small(t);
      await go(t, app(mapWithBanner(() {}), scale: 2));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.text('Coming soon'), findsOneWidget);
    });
  });

  group('share', () {
    testWidgets('card: semantics label and legend icon + label', (t) async {
      small(t);
      await go(t, app(Center(child: handCard())));
      for (final l in ['Been', 'Lived', 'Wishlist', '6%', '12 of 197', '4 of 6']) {
        expect(find.text(l), findsOneWidget);
      }
      final legend = find.ancestor(of: find.text('Lived'), matching: find.byType(Row)).first;
      expect(find.descendant(of: legend, matching: find.byIcon(Icons.home_rounded)), findsOneWidget);
      final h = t.ensureSemantics();
      expect(find.bySemanticsLabel(RegExp('World map image. 12 of 197 countries')), findsOneWidget);
      h.dispose();
      expect(t.takeException(), isNull);
    });

    testWidgets('card ignores the user text scale (fixed image)', (t) async {
      small(t);
      await go(t, app(Center(child: handCard()), scale: 2));
      expect(t.takeException(), isNull);
      expect(t.getSize(find.byType(ShareCard)), ShareCard.size);
    });

    testWidgets('page: card in the capture boundary; Share calls back once', (t) async {
      small(t);
      var shares = 0;
      final key = GlobalKey();
      await go(t, app(ShareView(captureKey: key, card: handCard(), onShare: () => shares++)));
      expect(key.currentContext!.findRenderObject(), isA<RenderRepaintBoundary>());
      expect(key.currentContext!.size, ShareCard.size);
      await t.tap(find.byKey(const Key('share-button')));
      expect(shares, 1);
    });

    testWidgets('page: loading and error turn Share off', (t) async {
      small(t);
      var shares = 0;
      await go(t, app(shareView(onShare: () => shares++)));
      expect(find.text('Making your map image…'), findsOneWidget);
      await t.tap(find.byKey(const Key('share-button')));
      await go(t, app(shareView(card: handCard(), error: 'Map not ready. Try again later.', onShare: () => shares++)));
      expect(find.text('Map not ready. Try again later.'), findsOneWidget);
      await t.tap(find.byKey(const Key('share-button')));
      expect(shares, 0);
    });

    testWidgets('page: busy ignores taps', (t) async {
      small(t);
      var shares = 0;
      await go(t, app(shareView(card: handCard(), busy: true, onShare: () => shares++)));
      await t.tap(find.byKey(const Key('share-button')));
      await t.pump(const Duration(milliseconds: 100));
      expect(shares, 0);
    });

    testWidgets('page: 48 dp targets, no overflow at 200% text', (t) async {
      small(t);
      await go(t, app(shareView(card: handCard())));
      await expectTargets(t);
      await go(t, app(shareView(card: handCard()), scale: 2));
      await t.drag(find.byType(SingleChildScrollView).first, const Offset(0, -4000));
      await t.pump();
      expect(t.takeException(), isNull);
    });
  });

  group('stats share button', () {
    const values = (countries: '12 of 197', percent: '6%', continents: '3 of 6');

    testWidgets('shows only with onShare; tap calls back', (t) async {
      small(t);
      await go(t, app(StatsTabView(
        countries: values.countries, percent: values.percent, continents: values.continents,
        includeTerritories: false,
      )));
      expect(find.byKey(const Key('stats-share')), findsNothing);
      var taps = 0;
      await go(t, app(StatsTabView(
        countries: values.countries, percent: values.percent, continents: values.continents,
        includeTerritories: false, onShare: () => taps++,
      )));
      await t.tap(find.text('Share my map'));
      expect(taps, 1);
      await expectTargets(t);
    });

    testWidgets('no overflow at 200% text', (t) async {
      small(t);
      await go(t, app(StatsTabView(includeTerritories: false, onShare: () {}), scale: 2));
      await t.drag(find.byType(SingleChildScrollView).first, const Offset(0, -4000));
      await t.pump();
      expect(t.takeException(), isNull);
      expect(find.text('Share my map'), findsOneWidget);
    });
  });
}
