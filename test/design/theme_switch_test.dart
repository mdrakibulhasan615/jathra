import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/design/design.dart';
import 'package:summit_tracker/main.dart';

Brightness brightness(WidgetTester t) =>
    Theme.of(t.element(find.byType(DesignDemoScreen))).brightness;

ShatterTransitionState shatter(WidgetTester t) =>
    t.state<ShatterTransitionState>(find.byType(ShatterTransition));

Future<void> tapMode(WidgetTester t, String label) async {
  // The thumb repeats the chosen label, so take the first match (the row label).
  await t.ensureVisible(find.text(label).first);
  await t.pump(); // no settle: the demo has a looping spinner
  await t.tap(find.text(label).first);
  await t.pump();
  await t.pump(const Duration(milliseconds: 350)); // the thumb slides, then the glass cracks
}

/// Same wiring as MainApp, with a fake capture: `toImage` can hang in tests.
Widget harness(ThemeController c, ShatterCapture capture) => ListenableBuilder(
      listenable: c,
      builder: (_, _) => MaterialApp(
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        themeMode: c.mode,
        themeAnimationDuration: Duration.zero,
        builder: (_, child) => ShatterTransition(
            mode: c.mode, onModeChanged: c.setMode, capture: capture, child: child!),
        home: const DesignDemoScreen(),
      ),
    );

void main() {
  test('ThemeController notifies only on change', () {
    final c = ThemeController();
    var n = 0;
    c.addListener(() => n++);
    expect(c.mode, ThemeMode.system);
    c.setMode(ThemeMode.system);
    c.setMode(ThemeMode.dark);
    c.setMode(ThemeMode.dark);
    expect((c.mode, n), (ThemeMode.dark, 1));
  });

  testWidgets('toggle changes brightness', (t) async {
    t.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await t.pumpWidget(const MainApp(home: DesignDemoScreen()));
    expect(brightness(t), Brightness.light);
    await tapMode(t, 'Dark');
    await t.pumpAndSettle();
    expect(brightness(t), Brightness.dark);
    await tapMode(t, 'Light');
    await t.pumpAndSettle();
    expect(brightness(t), Brightness.light);
  });

  testWidgets('reduce motion: theme changes at once, no overlay', (t) async {
    t.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await t.pumpWidget(const MainApp(home: DesignDemoScreen()));
    await tapMode(t, 'Dark');
    await t.pump();
    expect(brightness(t), Brightness.dark);
    expect(shatter(t).running, isFalse);
  });

  testWidgets('same brightness: no overlay', (t) async {
    final c = ThemeController()..setMode(ThemeMode.light);
    addTearDown(c.dispose);
    var captured = 0;
    await t.pumpWidget(harness(c, (_, _) async {
      captured++;
      throw StateError('must not capture');
    }));
    await tapMode(t, 'System'); // platform is light
    await t.pump();
    expect((c.mode, captured, shatter(t).running), (ThemeMode.system, 0, false));
  });

  testWidgets('animation: overlay shows, then goes, image disposed', (t) async {
    final img = (await t.runAsync(() => createTestImage(width: 4, height: 4)))!;
    final c = ThemeController();
    addTearDown(c.dispose);
    await t.pumpWidget(harness(c, (_, _) async => img));
    await tapMode(t, 'Dark');
    await t.pump();
    await t.pump();
    expect(shatter(t).running, isTrue);
    expect(brightness(t), Brightness.dark);
    await t.pump(const Duration(milliseconds: 1300));
    await t.pump();
    expect(shatter(t).running, isFalse);
    expect(img.debugDisposed, isTrue);
    expect(t.takeException(), isNull);
  });

  testWidgets('second tap cancels the running transition', (t) async {
    final imgs = <ui.Image>[
      for (var i = 0; i < 2; i++)
        (await t.runAsync(() => createTestImage(width: 4, height: 4)))!,
    ];
    var next = 0;
    final c = ThemeController();
    addTearDown(c.dispose);
    await t.pumpWidget(harness(c, (_, _) async => imgs[next++]));
    await tapMode(t, 'Dark');
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    expect(shatter(t).running, isTrue);
    await tapMode(t, 'Light');
    await t.pump();
    expect((next, c.mode, shatter(t).running), (2, ThemeMode.light, true));
    expect(imgs[0].debugDisposed, isTrue);
    await t.pump(const Duration(milliseconds: 1300));
    await t.pump();
    expect(shatter(t).running, isFalse);
    expect(imgs[1].debugDisposed, isTrue);
    expect(brightness(t), Brightness.light);
    expect(t.takeException(), isNull);
  });

  testWidgets('dispose mid-animation: no error, image disposed', (t) async {
    final img = (await t.runAsync(() => createTestImage(width: 4, height: 4)))!;
    final c = ThemeController();
    addTearDown(c.dispose);
    await t.pumpWidget(harness(c, (_, _) async => img));
    await tapMode(t, 'Dark');
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    expect(shatter(t).running, isTrue);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(milliseconds: 1300));
    expect(img.debugDisposed, isTrue);
    expect(t.takeException(), isNull);
  });

  Future<void> rawTap(WidgetTester t, String label) async {
    await t.ensureVisible(find.text(label).first);
    await t.pump();
    await t.tap(find.text(label).first);
    await t.pump();
  }

  testWidgets('slide first: no capture and no theme change until the slide ends, then glass', (t) async {
    final img = (await t.runAsync(() => createTestImage(width: 4, height: 4)))!;
    var captured = 0;
    final c = ThemeController();
    addTearDown(c.dispose);
    await t.pumpWidget(harness(c, (_, _) async => (() { captured++; return img; })()));
    await rawTap(t, 'Dark');
    await t.pump(const Duration(milliseconds: 100));
    expect((captured, c.mode, shatter(t).running, brightness(t)),
        (0, ThemeMode.system, false, Brightness.light));
    await t.pump(const Duration(milliseconds: 300)); // slide (300 ms) done
    await t.pump();
    expect((captured, c.mode, shatter(t).running, brightness(t)),
        (1, ThemeMode.dark, true, Brightness.dark));
    await t.pump(const Duration(milliseconds: 1300));
    await t.pump();
    expect(shatter(t).running, isFalse);
    expect(t.takeException(), isNull);
  });

  testWidgets('tap during the slide: last choice wins, no overlay for same brightness, no error', (t) async {
    var captured = 0;
    final c = ThemeController();
    addTearDown(c.dispose);
    await t.pumpWidget(harness(c, (_, _) async {
      captured++;
      throw StateError('must not capture');
    }));
    await rawTap(t, 'Dark');
    await t.pump(const Duration(milliseconds: 100));
    await rawTap(t, 'Light'); // platform is light: same brightness as system
    await t.pump(const Duration(milliseconds: 100));
    await rawTap(t, 'Light'); // same target again: ignored
    await t.pump(const Duration(milliseconds: 500));
    await t.pump();
    expect((captured, c.mode, shatter(t).running, brightness(t)),
        (0, ThemeMode.light, false, Brightness.light));
    expect(t.takeException(), isNull);
  });

  test('shards tile the screen: total area equals the screen, no gaps', () {
    for (final (size, origin, lite) in [
      (const Size(400, 800), const Offset(200, 600), false),
      (const Size(400, 800), const Offset(60, 40), false),
      (const Size(800, 400), const Offset(700, 390), true),
    ]) {
      final shards = buildShards(size, origin, 7, lite: lite);
      final sum = shards.fold<double>(0, (a, s) => a + polygonArea(s.pts));
      expect((sum - size.width * size.height).abs() / (size.width * size.height), lessThan(.01));
      expect(shards.length, inInclusiveRange(lite ? 12 : 30, 90));
    }
  });

  testWidgets('animation ends with no overlay (painter builds and paints)', (t) async {
    final img = (await t.runAsync(() => createTestImage(width: 8, height: 8)))!;
    final c = ThemeController();
    addTearDown(c.dispose);
    await t.pumpWidget(harness(c, (_, _) async => img));
    await tapMode(t, 'Dark');
    await t.pump();
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 200)); // paints at several progress values
    }
    await t.pump();
    expect(shatter(t).running, isFalse);
    expect(find.byType(CustomPaint).evaluate().where((e) => e.widget is CustomPaint && (e.widget as CustomPaint).painter is GlassPainter), isEmpty);
    expect(t.takeException(), isNull);
  });
}
