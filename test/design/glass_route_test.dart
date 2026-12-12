import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/app/shell.dart';
import 'package:summit_tracker/design/design.dart';

// T-023 bug: open "Share my map", close it -> the pill glass shifts left and is cut off.
// Root cause: the Android pop transition paints the shell into a snapshot while it slides.
// A shell repaint at the start of the pop (here: a Stats tab update) runs Glass.paint with the
// slid transform. When the snapshot ends, the live layer is reused, so the shader rect stayed slid.
void main() {
  testWidgets('pill glass shader rect follows the route transition to its end', (t) async {
    final nav = GlobalKey<NavigatorState>();
    final tick = ValueNotifier(0);
    addTearDown(tick.dispose);
    await t.pumpWidget(MaterialApp(
      navigatorKey: nav,
      theme: ThemeData(platform: TargetPlatform.android),
      home: Shell(
        mapTab: const SizedBox.expand(),
        // Stands in for a Stats tab update: it repaints the shell page.
        mountainsTab: const SizedBox(),
        statsTab: ValueListenableBuilder<int>(
          valueListenable: tick,
          builder: (_, v, _) => ColoredBox(color: Color(0x01000000 * (v % 2))),
        ),
        settingsTab: const SizedBox(),
        initialIndex: 2,
      ),
    ));
    final glass = find.descendant(of: find.byType(BottomPill), matching: find.byType(Glass));
    RenderObject box() => t.renderObject(find.descendant(
        of: glass, matching: find.byWidgetPredicate((w) => w.runtimeType.toString() == '_GlassFilter')));
    final before = t.getRect(glass);
    expect(glassPaintedRect(box()), before);
    expect(glassRouteMoving(box()), isFalse);

    nav.currentState!.push(MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Text('Share my map'))));
    await t.pumpAndSettle();
    nav.currentState!.pop();
    tick.value++; // one repaint of the shell page as the pop starts
    await t.pump();
    await t.pump(const Duration(milliseconds: 20));
    expect(glassPaintedRect(box())!.left, lessThan(before.left)); // painted while the shell is slid
    // Fix loop 4: the pop fades the shell (offscreen layer), so the shader glass goes frosted mid-pop.
    expect(glassRouteMoving(box()), isTrue);
    await t.pumpAndSettle();

    expect(t.getRect(glass), before);
    expect(glassPaintedRect(box()), before);
    expect(glassRouteMoving(box()), isFalse);
  });
}
