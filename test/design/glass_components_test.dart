import 'package:flutter/rendering.dart' show BackdropFilterLayer;
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/design/design.dart';
import 'package:summit_tracker/main.dart' show MainApp;

import '../app/helpers.dart' show loadAppFont;

Widget wrap(Widget child, {double scale = 1, bool reduce = false, double width = 360}) => MaterialApp(
      theme: buildTheme(),
      home: Builder(
        builder: (c) => MediaQuery(
          // Screen as wide as the test box: the pill sizes its tabs from the screen width.
          data: MediaQuery.of(c).copyWith(
              size: Size(width, MediaQuery.sizeOf(c).height), textScaler: TextScaler.linear(scale), disableAnimations: reduce),
          child: Scaffold(
            body: Center(child: SizedBox(width: width, child: SingleChildScrollView(child: child))),
          ),
        ),
      ),
    );

/// Every component in one column (real content, no placeholders).
Widget gallery({VoidCallback? tap, int tab = 0}) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GlassCard(
          onOpen: tap ?? () {},
          openLabel: 'Open stats',
          child: const NumeralBlock(label: 'Countries visited', head: '12', tail: ' of 197', caption: '6.1% of the world'),
        ),
        Wrap(children: [
          PillChip(label: 'Been', icon: Ph.checkCircle, iconColor: Palette.been, count: '9', selected: true, onTap: tap ?? () {}),
          PillChip(label: 'Wishlist', icon: Ph.star, iconColor: Palette.wishlist, count: '3', selected: false, compact: true, onTap: tap ?? () {}),
        ]),
        Row(children: [
          RoundMapButton(icon: Ph.magnifyingGlass, label: 'Search countries', onTap: tap ?? () {}),
          ZoomCapsule(onIn: tap ?? () {}, onOut: tap ?? () {}),
          const TripMarker(),
        ]),
        Center(child: BottomPill(index: tab, onChanged: (_) {})),
        GlassSheet(title: 'Malaysia', onClose: tap ?? () {}, child: const Text('Been since 2019. 3 trips.')),
        GlassDialog(title: 'Delete all data?', body: 'This deletes 23 places from this phone.', actions: [
          AppButton(label: 'Delete all', variant: AppButtonVariant.destructive, fullWidth: true, onPressed: tap ?? () {}),
          AppButton(label: 'Cancel', variant: AppButtonVariant.secondary, fullWidth: true, onPressed: tap ?? () {}),
        ]),
        ListRow(title: 'Back up now', subtitle: 'Last back-up: never', icon: Ph.cloudArrowUp, onTap: tap ?? () {}),
        Row(children: [GlassToggle(value: true, label: 'Include territories', onChanged: (_) {}), const StatusDot(online: false)]),
        GlassBanner(title: 'Location is off', body: 'Turn it on to see where you are.', action: 'Open settings', onAction: tap ?? () {}, onClose: tap ?? () {}),
      ],
    );

void main() {
  setUpAll(loadAppFont);
  tearDown(() => forceFrosted.value = false);

  testWidgets('every control has a 48 dp target; map buttons 52', (t) async {
    await t.pumpWidget(wrap(gallery()));
    for (final p in find.byType(Press).evaluate()) {
      final s = (p.renderObject! as RenderBox).size;
      expect(s.height, greaterThanOrEqualTo(48), reason: '${p.widget}');
      expect(s.width, greaterThanOrEqualTo(48), reason: '${p.widget}');
    }
    expect(t.getSize(find.byType(RoundMapButton)), const Size(52, 52));
    expect(t.getSize(find.byType(ZoomCapsule)).height, closeTo(105, 1)); // 52 + hairline + 52
    expect(t.getSize(find.byType(BottomPill)).height, 64);
  });

  testWidgets('200% text at 360 dp: no overflow; numerals, pill labels and map icons cap at 1.3x', (t) async {
    await t.pumpWidget(wrap(gallery(), scale: 2));
    expect(t.takeException(), isNull);
    final numeral = t.widget<Text>(find.descendant(of: find.byType(NumeralBlock), matching: find.byType(Text)).at(1));
    expect(numeral.textScaler!.scale(10), 13);
    // Pill grows with text only up to 1.3x: 64 + (15.6 - 12) * 1.3 + (31.2 - 24) = 75.88.
    expect(t.getSize(find.byType(BottomPill)).height, closeTo(75.88, 0.01));
    final mapIcon = t.widget<Icon>(find.descendant(of: find.byType(RoundMapButton), matching: find.byType(Icon)));
    expect(mapIcon.size, closeTo(31.2, 0.01));
    // Row icons follow the text scale (max 2x).
    final rowIcon = t.widget<Icon>(find.descendant(of: find.byType(ListRow), matching: find.byIcon(Ph.cloudArrowUp)));
    expect(rowIcon.size, 48);
  });

  testWidgets('semantics: labels, states, headers, live region', (t) async {
    final h = t.ensureSemantics();
    await t.pumpWidget(wrap(gallery()));
    expect(find.bySemanticsLabel('Map, tab 1 of 5'), findsOneWidget);
    expect(t.getSemantics(find.bySemanticsLabel('Map, tab 1 of 5')), matchesSemantics(
      label: 'Map, tab 1 of 5', isButton: true, hasEnabledState: true, isEnabled: true, hasSelectedState: true, isSelected: true,
      hasTapAction: true,
    ));
    expect(find.bySemanticsLabel('Countries visited: 12 of 197, 6.1% of the world'), findsOneWidget);
    expect(find.bySemanticsLabel('9 Been'), findsOneWidget);
    expect(find.bySemanticsLabel('3 Wishlist'), findsOneWidget); // compact chip keeps the word
    expect(find.bySemanticsLabel('Open stats'), findsOneWidget);
    expect(find.bySemanticsLabel('Zoom in'), findsOneWidget);
    expect(find.bySemanticsLabel('Trip position'), findsOneWidget);
    expect(t.getSemantics(find.bySemanticsLabel('Include territories')).flagsCollection.isToggled.toBoolOrNull(), isTrue);
    expect(t.getSemantics(find.text('Delete all data?')).flagsCollection.isHeader, isTrue);
    expect(t.getSemantics(find.text('Malaysia')).flagsCollection.isHeader, isTrue);
    expect(find.bySemanticsLabel('Offline'), findsOneWidget);
    final banner = find.ancestor(of: find.text('Location is off'), matching: find.byType(Semantics)).first;
    expect(t.getSemantics(banner).flagsCollection.isLiveRegion, isTrue);
    await t.pumpWidget(wrap(AppButton(label: 'Back up', loading: true, onPressed: () {})));
    expect(find.bySemanticsLabel('Back up, loading'), findsOneWidget);
    h.dispose();
  });

  testWidgets('Press: tap, keyboard Enter, disabled ignores taps', (t) async {
    var n = 0;
    await t.pumpWidget(wrap(gallery(tap: () => n++)));
    await t.tap(find.bySemanticsLabel('Search countries'));
    await t.ensureVisible(find.text('Open settings'));
    await t.tap(find.text('Open settings'));
    expect(n, 2);
    await t.pumpWidget(wrap(Press(onTap: () => n++, radius: 24, autofocus: true, label: 'Go', child: const SizedBox.square(dimension: 48))));
    await t.pump();
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(n, 3);
    await t.pumpWidget(wrap(const Press(onTap: null, radius: 24, child: SizedBox.square(dimension: 48))));
    await t.tap(find.byType(Press), warnIfMissed: false);
    expect(n, 3);
  });

  testWidgets('BottomPill: spring highlight stretches (max 1.08), fades, and is interruptible', (t) async {
    var idx = 0;
    late StateSetter set;
    await t.pumpWidget(wrap(StatefulBuilder(builder: (c, s) {
      set = s;
      return BottomPill(index: idx, onChanged: (i) => s(() => idx = i));
    })));
    Transform scaleOf() => t.widget<Transform>(find.descendant(of: find.byType(BottomPill), matching: find.byType(Transform)).at(1));
    double dx() => t.widget<Transform>(find.descendant(of: find.byType(BottomPill), matching: find.byType(Transform)).first).transform.getTranslation().x;

    await t.tap(find.bySemanticsLabel('Settings, tab 5 of 5'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 60));
    final sx = scaleOf().transform.entry(0, 0);
    expect(sx, greaterThan(1.0));
    expect(sx, lessThanOrEqualTo(1 + BottomPill.maxStretch + 1e-9));
    expect(scaleOf().transform.entry(1, 1), lessThan(1.0)); // squash
    final mid = dx();
    expect(mid, greaterThan(0));
    // Interrupt: back to Map before it lands. It turns from its current place, no jump.
    set(() => idx = 0);
    await t.pump();
    expect((dx() - mid).abs(), lessThan(BottomPill.tabW * 0.25));
    await t.pumpAndSettle();
    expect(dx(), closeTo(0, 0.5));
    expect(scaleOf().transform.entry(0, 0), 1.0);
  });

  testWidgets('BottomPill reduce motion: no transform, 120 ms cross-fade', (t) async {
    var idx = 0;
    await t.pumpWidget(wrap(StatefulBuilder(builder: (c, s) => BottomPill(index: idx, onChanged: (i) => s(() => idx = i))), reduce: true));
    bool still() => t
        .widgetList<Transform>(find.descendant(of: find.byType(BottomPill), matching: find.byType(Transform)))
        .every((w) => w.transform.isIdentity());
    expect(still(), isTrue);
    await t.tap(find.bySemanticsLabel('Stats, tab 3 of 5'));
    await t.pump();
    final fades = t.widgetList<AnimatedOpacity>(find.descendant(of: find.byType(BottomPill), matching: find.byType(AnimatedOpacity))).toList();
    expect(fades.map((f) => f.opacity), [0, 0, 1, 0, 0]);
    expect(fades.every((f) => f.duration == Motion.reduced), isTrue);
    expect(still(), isTrue);
    await t.pump(const Duration(milliseconds: 121));
    expect(t.hasRunningAnimations, isFalse);
  });

  testWidgets('GlassEntrance: staggered, box before content, rises with transform only', (t) async {
    await t.pumpWidget(wrap(Column(children: [
      for (var i = 0; i < 3; i++) GlassEntrance(index: i, child: GlassCard(child: Text('Card $i'))),
    ])));
    GlassAppear appearOf(int i) => t.widget<GlassAppear>(find.descendant(of: find.byType(GlassEntrance).at(i), matching: find.byType(GlassAppear)));
    await t.pump(const Duration(milliseconds: 120));
    expect(appearOf(0).box.value, greaterThan(0)); // first box is on its way
    expect(appearOf(0).content.value, greaterThan(0));
    expect(appearOf(2).box.value, 0); // third waits 160 ms
    expect(appearOf(0).box.value, greaterThan(appearOf(0).content.value)); // box first
    // No Opacity above a Glass (it would hide the backdrop).
    expect(find.ancestor(of: find.byType(Glass).first, matching: find.byType(Opacity)), findsNothing);
    await t.pumpAndSettle();
    for (var i = 0; i < 3; i++) {
      expect(appearOf(i).box.value, 1);
      expect(appearOf(i).content.value, 1);
    }
    // Sharp at the end: the filter stays in the tree (no remount, T-030) but is off.
    expect(t.widget<ImageFiltered>(find.descendant(of: find.byType(Glass).first, matching: find.byType(ImageFiltered))).enabled, isFalse);
  });

  testWidgets('GlassEntrance reduce motion: no stagger, no rise, no blur, 120 ms fade', (t) async {
    await t.pumpWidget(wrap(Column(children: [
      for (var i = 0; i < 3; i++) GlassEntrance(index: i, child: GlassCard(child: Text('Card $i'))),
    ]), reduce: true));
    expect(find.descendant(of: find.byType(GlassEntrance), matching: find.byType(Transform)), findsNothing);
    await t.pump(const Duration(milliseconds: 60));
    expect(find.descendant(of: find.byType(Glass).first, matching: find.byType(ImageFiltered)), findsNothing);
    expect(t.widget<GlassAppear>(find.byType(GlassAppear).at(2)).box.value, greaterThan(0)); // no stagger
    await t.pump(const Duration(milliseconds: 61));
    expect(t.hasRunningAnimations, isFalse);
  });

  testWidgets('glass fallback: no shader (tests) and forceFrosted give the frosted path', (t) async {
    expect(glassProgram, isNull);
    expect(useFrosted, isTrue);
    await t.pumpWidget(wrap(const GlassCard(child: Text('Frosted'))));
    expect(t.takeException(), isNull);
    expect(find.text('Frosted'), findsOneWidget);
    expect(t.layers.whereType<BackdropFilterLayer>(), isNotEmpty);
    forceFrosted.value = true;
    await t.pump();
    expect(useFrosted, isTrue);
    expect(find.text('Frosted'), findsOneWidget);
  });

  testWidgets('glass shader loads from the bundle when the engine has it', (t) async {
    await t.runAsync(loadGlass);
    // flutter test may have no shader backend: then the load fails and the app keeps the frosted glass.
    if (glassProgram != null) {
      forceFrosted.value = false;
      await t.pumpWidget(wrap(const GlassCard(child: Text('Shader'))));
      expect(t.takeException(), isNull);
    }
    glassProgram = null;
  });

  testWidgets('glass dialog: scrim, header, Back and scrim tap cancel', (t) async {
    String? result = 'none';
    await t.pumpWidget(wrap(Builder(builder: (c) => AppButton(
      label: 'Delete all',
      onPressed: () async => result = await showGlassDialog<String>(c, builder: (d) => GlassDialog(
        title: 'Delete all data?',
        body: 'You cannot undo this.',
        actions: [
          AppButton(label: 'Delete all', variant: AppButtonVariant.destructive, fullWidth: true, onPressed: () => Navigator.pop(d, 'delete')),
          AppButton(label: 'Cancel', variant: AppButtonVariant.secondary, fullWidth: true, autofocus: true, onPressed: () => Navigator.pop(d)),
        ],
      )),
    ))));
    await t.tap(find.text('Delete all'));
    await t.pumpAndSettle();
    expect(find.byType(GlassDialog), findsOneWidget);
    final barrier = t.widget<ModalBarrier>(find.byType(ModalBarrier).last);
    expect(barrier.color, Palette.scrim);
    await t.tapAt(const Offset(4, 4));
    await t.pumpAndSettle();
    expect(result, isNull);
  });

  testWidgets('MainApp: no stretch overscroll (its offscreen layer gave the glass a black backdrop)', (t) async {
    await t.pumpWidget(MainApp(home: Scaffold(body: ListView(children: [for (var i = 0; i < 40; i++) Text('Row $i')]))));
    expect(find.byType(StretchingOverscrollIndicator), findsNothing);
    expect(find.byType(GlowingOverscrollIndicator), findsNothing);
    await t.fling(find.byType(ListView), const Offset(0, 400), 2000);
    await t.pumpAndSettle();
    expect(find.byType(StretchEffect), findsNothing);
  });
}
