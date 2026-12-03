import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/design/design.dart';

import '../app/helpers.dart' show loadAppFont;

// Tester (T-022): reduce-motion for Press, PillChip and GlassToggle; dialog Back cancels.
Widget _wrap(Widget child, {bool reduce = false}) => MaterialApp(
      theme: buildTheme(),
      home: Builder(
        builder: (c) => MediaQuery(
          data: MediaQuery.of(c).copyWith(disableAnimations: reduce),
          child: Scaffold(body: Center(child: child)),
        ),
      ),
    );

Widget _controls() => Column(mainAxisSize: MainAxisSize.min, children: [
      PillChip(label: 'Been', icon: Ph.checkCircle, iconColor: Palette.been, count: '9', selected: true, onTap: () {}),
      GlassToggle(value: true, label: 'Include territories', onChanged: (_) {}),
      Press(onTap: () {}, radius: 24, label: 'Go', child: const SizedBox.square(dimension: 48)),
    ]);

void main() {
  setUpAll(loadAppFont);

  testWidgets('reduce motion: press scale, chip and toggle animations take 0 ms', (t) async {
    await t.pumpWidget(_wrap(_controls(), reduce: true));
    for (final s in t.widgetList<AnimatedScale>(find.byType(AnimatedScale))) {
      expect(s.duration, Duration.zero);
    }
    final toggle = find.byType(GlassToggle);
    expect(t.widget<AnimatedContainer>(find.descendant(of: toggle, matching: find.byType(AnimatedContainer))).duration, Duration.zero);
    expect(t.widget<AnimatedAlign>(find.descendant(of: toggle, matching: find.byType(AnimatedAlign))).duration, Duration.zero);
    final g = await t.startGesture(t.getCenter(find.bySemanticsLabel('Go')));
    await t.pump();
    expect(t.hasRunningAnimations, isFalse);
    await g.up();
  });

  testWidgets('normal motion: press 120 ms, toggle 200 ms', (t) async {
    await t.pumpWidget(_wrap(_controls()));
    expect(t.widgetList<AnimatedScale>(find.byType(AnimatedScale)).every((s) => s.duration == Motion.press), isTrue);
    final toggle = find.byType(GlassToggle);
    expect(t.widget<AnimatedAlign>(find.descendant(of: toggle, matching: find.byType(AnimatedAlign))).duration, Motion.base);
  });

  testWidgets('glass dialog: Back cancels; Cancel gets the first focus', (t) async {
    String? result = 'none';
    await t.pumpWidget(_wrap(Builder(builder: (c) => AppButton(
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
    final focused = FocusManager.instance.primaryFocus?.context;
    expect(focused, isNotNull);
    expect(find.ancestor(of: find.byWidget(focused!.widget), matching: find.widgetWithText(AppButton, 'Cancel')), findsOneWidget);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.byType(GlassDialog), findsNothing);
    expect(result, isNull);
  });

  // Fix loop 1: an Opacity/FadeTransition above the glass gives it a black backdrop.
  Future<Finder> openDialog(WidgetTester t, {required bool reduce}) async {
    await t.pumpWidget(_wrap(reduce: reduce, Builder(builder: (c) => AppButton(
          label: 'Open',
          onPressed: () => showGlassDialog<void>(c, builder: (d) => const GlassDialog(title: 'Delete trip?', body: 'You cannot undo this.', actions: [])),
        ))));
    await t.tap(find.text('Open'));
    await t.pump();
    return find.descendant(of: find.byType(GlassDialog), matching: find.byType(Glass));
  }

  bool fadeAbove(WidgetTester t, Finder glass) =>
      find.ancestor(of: glass, matching: find.byWidgetPredicate((w) => w is FadeTransition || w is Opacity)).evaluate().isNotEmpty;
  bool transformAbove(WidgetTester t, Finder glass) => find.ancestor(of: glass, matching: find.byType(Transform)).evaluate().isNotEmpty;

  testWidgets('glass dialog: no fade above the glass, mid-transition and open', (t) async {
    final glass = await openDialog(t, reduce: false);
    await t.pump(const Duration(milliseconds: 100));
    expect(glass, findsOneWidget);
    expect(fadeAbove(t, glass), isFalse);
    expect(transformAbove(t, glass), isTrue);
    await t.pumpAndSettle();
    expect(fadeAbove(t, glass), isFalse);
  });

  testWidgets('glass dialog: reduce motion opens at once with no transform', (t) async {
    final glass = await openDialog(t, reduce: true);
    expect(glass, findsOneWidget);
    expect(t.hasRunningAnimations, isFalse);
    expect(fadeAbove(t, glass), isFalse);
    expect(transformAbove(t, glass), isFalse);
  });

  testWidgets('trip marker: heading 0 turns the NW glyph by +pi/4 to north', (t) async {
    await t.pumpWidget(_wrap(const TripMarker()));
    final rot = t.widget<Transform>(find.ancestor(of: find.byIcon(Ph.navigationArrow), matching: find.byType(Transform)).first);
    expect(math.atan2(rot.transform.entry(1, 0), rot.transform.entry(0, 0)), closeTo(math.pi / 4, 1e-9));
  });
}
