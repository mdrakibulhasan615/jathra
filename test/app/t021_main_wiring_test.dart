// T-021 Tester retest: real MainApp wiring (AppScope above the Navigator).
// Every pushed route, sheet, and dialog must find AppScope. Theme switch must still work.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/app/settings/settings_service.dart';
import 'package:summit_tracker/app/share/share_flow.dart';
import 'package:summit_tracker/app/shell.dart';
import 'package:summit_tracker/data/data.dart';
import 'package:summit_tracker/design/design.dart';
import 'package:summit_tracker/main.dart';

import '../data/data_helpers.dart';
import 't020_logic_test.dart' show services, settle;

Future<AppDb> _boot(WidgetTester t) async {
  final db = await memDb(countries: fullFixture());
  await SettingsService(db).setQuickPickDone(true);
  t.view.physicalSize = const Size(1080, 2400);
  t.view.devicePixelRatio = 2.75;
  addTearDown(t.view.reset);
  await t.pumpWidget(MainApp(boot: () async => services(db, DriftPlacesRepository(db))));
  await settle(t);
  expect(find.byType(Shell), findsOneWidget);
  return db;
}

Future<void> _end(WidgetTester t) async {
  await t.pumpWidget(const SizedBox()); // MainApp.dispose closes the DB.
  await settle(t);
}

Future<void> _tab(WidgetTester t, String label) async {
  await t.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text(label)));
  await settle(t);
}

Future<void> _back(WidgetTester t) async {
  await t.state<NavigatorState>(find.byType(Navigator).first).maybePop();
  await t.pump();
  await t.pump(const Duration(milliseconds: 600));
}

void main() {
  testWidgets('MainApp: Stats -> Share my map opens SharePage with no AppScope error', (t) async {
    await _boot(t);
    await _tab(t, 'Stats');
    await t.tap(find.text('Share my map'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    expect(t.takeException(), isNull);
    expect(find.byType(SharePage), findsOneWidget);
    await _back(t);
    await _end(t);
  });

  testWidgets('MainApp: Settings credits sheet and delete dialog find AppScope', (t) async {
    await _boot(t);
    await _tab(t, 'Settings');
    await t.ensureVisible(find.text('Credits and map info'));
    await t.tap(find.text('Credits and map info'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    expect(t.takeException(), isNull);
    await _back(t);
    await t.ensureVisible(find.byKey(const Key('delete-all')));
    await t.tap(find.byKey(const Key('delete-all')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    expect(find.text('Delete all your data?'), findsOneWidget);
    await t.tap(find.text('Cancel'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    expect(t.takeException(), isNull);
    expect(find.text('Delete all your data?'), findsNothing);
    await _end(t);
  });

  testWidgets('MainApp: map search page opens with no AppScope error', (t) async {
    await _boot(t);
    await t.tap(find.bySemanticsLabel('Search countries'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    expect(t.takeException(), isNull);
    expect(find.byType(TextField), findsWidgets);
    await _back(t);
    await _end(t);
  });

  testWidgets('MainApp: theme switch Dark changes the theme and saves it', (t) async {
    final db = await _boot(t);
    t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await _tab(t, 'Settings');
    expect(ShatterTransition.maybeOf(t.element(find.byType(ThemeSwitch))), isNotNull);
    await t.tap(find.text('Dark'));
    for (var i = 0; i < 20; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    for (var i = 0; i < 20; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(t.takeException(), isNull);
    expect(Theme.of(t.element(find.byType(ThemeSwitch))).brightness, Brightness.dark);
    expect(await t.runAsync(() => SettingsService(db).themeMode), ThemeMode.dark);
    await _end(t);
  });
}
