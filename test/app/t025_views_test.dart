// T-025 Phase 1: glass restyle of the sheet, search, stats, settings, quick pick, banner, dialogs, snacks.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/app/backup/backup_banner.dart';
import 'package:summit_tracker/app/map/country_sheet.dart';
import 'package:summit_tracker/app/quick_pick/quick_pick_page.dart';
import 'package:summit_tracker/app/settings/settings_tab_view.dart';
import 'package:summit_tracker/app/shell.dart';
import 'package:summit_tracker/app/stats/stats_tab_view.dart';
import 'package:summit_tracker/data/place_status.dart';
import 'package:summit_tracker/design/design.dart';

import 'helpers.dart';

Widget _settings({double scale = 1}) => app(
  SettingsTabView(includeTerritories: false, onIncludeTerritories: (_) {}, onBulkAdd: () {}, onCredits: () {}, onDeleteAll: () {}),
  scale: scale,
);

const _stats = StatsTabView(
  countries: '12 of 197', percent: '6.1%', continents: '3 of 6', summits: '7', climbs: '12', highest: '4,806 m', highestName: 'Mont Blanc',
  includeTerritories: false,
);

/// A button that opens the country sheet for Malaysia.
Widget _sheetOpener({double scale = 1}) => app(
  // Bottom, small: a tap that passes the sheet (T-030) must not hit the opener again.
  Align(alignment: Alignment.bottomCenter, child: Builder(
    builder: (c) => TextButton(
      onPressed: () => showCountrySheet(
        c,
        iso3: 'MYS',
        name: 'Malaysia',
        status: PlaceStatus.lived,
        visits: 3,
        notes: 'Penang in May.',
        onStatus: (_) {},
        onClear: () {},
        onDetails: ({year, visits, notes}) {},
      ),
      child: const Text('open'),
    ),
  )),
  scale: scale,
);

void main() {
  setUpAll(loadAppFont);

  group('settings', () {
    testWidgets('no theme row; glass toggle and cards', (t) async {
      small(t);
      await t.pumpWidget(_settings());
      expect(find.textContaining(RegExp('theme|Theme|Dark|Light')), findsNothing);
      expect(find.byType(GlassToggle), findsOneWidget);
      expect(find.byType(GlassCard), findsNWidgets(3));
      expect(find.byType(Switch), findsNothing);
    });

    testWidgets('200% text: no overflow, 48 dp targets', (t) async {
      small(t);
      await t.pumpWidget(_settings(scale: 2));
      await t.drag(find.byType(SingleChildScrollView).first, const Offset(0, -4000));
      await t.pump();
      expect(t.takeException(), isNull);
      await expectTargets(t);
    });
  });

  group('delete-all dialog', () {
    testWidgets('glass dialog: Cancel first with focus, then Delete all', (t) async {
      small(t);
      await t.pumpWidget(app(Builder(
        builder: (c) => TextButton(onPressed: () => confirmDeleteAll(c), child: const Text('open')),
      )));
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      expect(find.byType(GlassDialog), findsOneWidget);
      final cancel = t.getRect(find.widgetWithText(AppButton, 'Cancel'));
      final delete = t.getRect(find.byKey(const Key('delete-all-confirm')));
      expect(cancel.bottom, lessThanOrEqualTo(delete.top));
      final focused = FocusManager.instance.primaryFocus!.context!;
      expect(find.ancestor(of: find.byWidget(focused.widget), matching: find.widgetWithText(AppButton, 'Cancel')), findsOneWidget);
    });
  });

  group('country sheet', () {
    testWidgets('opens as a glass sheet; status chips show icon + word; no X (T-030), a map tap closes', (t) async {
      small(t);
      await t.pumpWidget(_sheetOpener());
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      expect(find.byType(GlassSheet), findsOneWidget);
      expect(find.text('Malaysia'), findsOneWidget);
      for (final (word, kind) in [('Been', StatusKind.been), ('Lived', StatusKind.lived), ('Wishlist', StatusKind.wishlist)]) {
        final chip = find.ancestor(of: find.text(word), matching: find.byType(PillChip));
        expect(find.descendant(of: chip, matching: find.byIcon(StatusStyle.of(kind).icon!)), findsOneWidget, reason: word);
      }
      expect(t.widget<PillChip>(find.ancestor(of: find.text('Lived'), matching: find.byType(PillChip))).selected, isTrue);
      await expectTargets(t);
      expect(find.bySemanticsLabel('Close Malaysia'), findsNothing);
      await t.tapAt(const Offset(180, 20)); // map above the sheet
      await t.pumpAndSettle();
      expect(find.byType(GlassSheet), findsNothing);
    });

    testWidgets('Back closes the sheet', (t) async {
      small(t);
      await t.pumpWidget(_sheetOpener());
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(find.byType(GlassSheet), findsNothing);
    });

    testWidgets('slides 300 ms in, 200 ms out; reduce motion shows at once', (t) async {
      t.view.physicalSize = const Size(360, 640);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(_sheetOpener());
      await t.tap(find.text('open'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 150));
      final mid = t.getRect(find.byType(GlassSheet)).top;
      await t.pump(const Duration(milliseconds: 160));
      final end = t.getRect(find.byType(GlassSheet)).top;
      expect(mid, greaterThan(end)); // still moving up at 150 ms
      await t.binding.handlePopRoute();
      await t.pump();
      await t.pump(const Duration(milliseconds: 210));
      expect(find.byType(GlassSheet), findsNothing);

      t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await t.pump(); // MediaQuery picks up the flag
      await t.tap(find.text('open'));
      await t.pump();
      await t.pump();
      expect(t.getRect(find.byType(GlassSheet)).top, closeTo(end, 0.01));
    });

    testWidgets('200% text and keyboard: no overflow, sheet above the keyboard', (t) async {
      small(t);
      await t.pumpWidget(_sheetOpener(scale: 2));
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      t.view.viewInsets = const FakeViewPadding(bottom: 280);
      addTearDown(t.view.resetViewInsets);
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(t.getRect(find.byType(GlassSheet)).bottom, lessThanOrEqualTo(640 - 280 - Gap.x2 + 0.01));
    });
  });

  group('stats', () {
    testWidgets('numerals with dimmed tail; capped at 1.3x on 200% text, no overflow', (t) async {
      small(t);
      await t.pumpWidget(app(_stats, scale: 2));
      await t.pump();
      expect(find.text('12 of 197'), findsOneWidget);
      expect(find.text('6.1%'), findsOneWidget);
      // Plain counts (summits, climbs) have no tail.
      for (final b in t.widgetList<NumeralBlock>(find.byType(NumeralBlock)).where((b) => b.tail.isNotEmpty || !{'Summits climbed', 'Total climbs'}.contains(b.label))) {
        expect(b.tail, isNotEmpty);
      }
      final rich = find.descendant(of: find.byType(NumeralBlock), matching: find.byType(RichText));
      for (final r in t.widgetList<RichText>(rich)) {
        if (r.text.toPlainText().contains(RegExp(r'\d'))) expect(r.textScaler.scale(10), lessThanOrEqualTo(13.0 + 1e-9));
      }
      await t.drag(find.byType(SingleChildScrollView).first, const Offset(0, -4000));
      await t.pump();
      expect(t.takeException(), isNull);
    });

    testWidgets('split keeps the head and dims the tail', (t) async {
      expect(splitNumeral('12 of 197'), ('12', ' of 197'));
      expect(splitNumeral('6.1%'), ('6', '.1%'));
      expect(splitNumeral('–'), ('–', ''));
    });

    testWidgets('staggered glass entrance (80 ms apart)', (t) async {
      t.view.physicalSize = const Size(400, 800);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(app(_stats));
      await t.pump(const Duration(milliseconds: 60));
      double box(int i) => t
          .widget<GlassAppear>(find.descendant(of: find.byType(GlassEntrance).at(i), matching: find.byType(GlassAppear)))
          .box
          .value;
      expect(box(0), greaterThan(0));
      expect(box(2), 0);
      await t.pumpAndSettle();
      expect(box(2), 1);
    });

    testWidgets('reduce motion: no rise, done in 120 ms', (t) async {
      small(t);
      await t.pumpWidget(app(_stats));
      expect(find.descendant(of: find.byType(GlassEntrance), matching: find.byType(Transform)), findsNothing);
      await t.pump(const Duration(milliseconds: 130));
      expect(t.hasRunningAnimations, isFalse);
    });

    testWidgets('entrance waits while the tab is hidden (TickerMode off)', (t) async {
      final on = ValueNotifier(false);
      addTearDown(on.dispose);
      await t.pumpWidget(app(ValueListenableBuilder<bool>(
        valueListenable: on,
        builder: (_, v, child) => TickerMode(enabled: v, child: child!),
        child: _stats,
      )));
      await t.pump(const Duration(seconds: 2));
      GlassAppear first() => t.widget<GlassAppear>(find.descendant(of: find.byType(GlassEntrance).first, matching: find.byType(GlassAppear)));
      expect(first().box.value, 0);
      on.value = true;
      await t.pumpAndSettle();
      expect(first().box.value, 1);
    });
  });

  testWidgets('banner at 200% text: "Back up" label stays on one line, no overflow', (t) async {
    small(t);
    await t.pumpWidget(app(BackupBanner(entries: 10, onNotNow: () {}), scale: 2));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    final label = t.renderObject<RenderBox>(find.text('Back up'));
    // One line: the label gets at least its full one-line width.
    expect(label.size.width, greaterThanOrEqualTo(label.getMaxIntrinsicWidth(double.infinity) - 0.5));
  });

  testWidgets('quick pick locked row at 200% text: "Wishlist" chip stays on one line, no overflow', (t) async {
    small(t);
    const sections = <QuickPickSection>[
      (continent: 'Africa', rows: [(iso3: 'COD', name: 'Democratic Republic of the Congo')]),
    ];
    await t.pumpWidget(app(
      QuickPickView(
        sections: sections,
        existing: const {'COD': PlaceStatus.wishlist},
        picked: const {},
        onToggle: (_) {},
        onSkip: () {},
        onDone: () {},
      ),
      scale: 2,
    ));
    await t.pump();
    expect(t.takeException(), isNull);
    final label = t.renderObject<RenderBox>(find.text('Wishlist'));
    expect(label.size.width, greaterThanOrEqualTo(label.getMaxIntrinsicWidth(double.infinity) - 0.5));
    final row = t.getRect(find.byKey(const Key('quick-pick-locked-COD')));
    expect(t.getRect(find.byType(PillChip)).right, lessThanOrEqualTo(row.right + 0.01));
  });

  testWidgets('snack messages float above the pill (with a safe bottom inset)', (t) async {
    small(t);
    t.view.padding = const FakeViewPadding(bottom: 60);
    addTearDown(t.view.resetPadding);
    await t.pumpWidget(app(Shell(
      initialIndex: 4,
      mapTab: const SizedBox.expand(),
      mountainsTab: const SizedBox(),
      statsTab: const SizedBox(),
      settingsTab: Builder(
        builder: (c) => Center(
          child: TextButton(
            onPressed: () => ScaffoldMessenger.of(c).showSnackBar(const SnackBar(content: Text('Not saved. Try again.'))),
            child: const Text('go'),
          ),
        ),
      ),
    )));
    await t.tap(find.text('go'));
    await t.pumpAndSettle();
    final snack = find.descendant(of: find.byType(SnackBar), matching: find.byType(Material)).first;
    expect(t.widget<Material>(snack).color, Palette.bgRaised);
    final pill = t.getRect(find.byType(BottomPill));
    expect(t.getRect(snack).bottom, lessThanOrEqualTo(pill.top - Gap.x2 + 0.01));
  });
}
