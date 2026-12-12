// T-047 (written first): export key 'social' and the Settings support row.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/app/account/export.dart';
import 'package:summit_tracker/app/settings/settings_tab_view.dart';
import 'package:summit_tracker/app/support.dart';
import 'package:summit_tracker/design/design.dart';

import 'helpers.dart';

void main() {
  setUpAll(loadAppFont);

  test("export: 'social' carries the server data; null when signed out", () {
    Map<String, Object?> build(Map<String, Object?>? social) => buildExport(
          exportedAt: DateTime.utc(2026, 12, 12),
          places: const [],
          areaMarks: const [],
          settings: const {},
          social: social,
        );
    const social = {'username': 'alice', 'friends': <Object>[], 'blocks': <Object>[], 'suspended': null};
    expect(build(social)['social'], social);
    expect(build(null)['social'], isNull);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('Settings About: support row with the one address, scale $scale', (t) async {
      t.view.physicalSize = const Size(360, 800);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(MaterialApp(
        theme: buildTheme(),
        builder: (ctx, w) => MediaQuery(data: MediaQuery.of(ctx).copyWith(textScaler: TextScaler.linear(scale)), child: w!),
        home: Scaffold(
          body: SettingsTabView(
              includeTerritories: false, onIncludeTerritories: (_) {}, onBulkAdd: () {}, onCredits: () {}, onDeleteAll: () {}),
        ),
      ));
      final row = find.byKey(const Key('support-row'));
      await t.scrollUntilVisible(row, 100, scrollable: find.byType(Scrollable).first);
      expect(find.descendant(of: row, matching: find.text('Contact support')), findsOneWidget);
      final mail = t.widget<SelectableText>(find.descendant(of: row, matching: find.byType(SelectableText)));
      expect(mail.data, supportEmail);
      expect(t.getSize(row).height, greaterThanOrEqualTo(56));
      expect(t.getTopLeft(row).dy, greaterThan(t.getTopLeft(find.text('Licences')).dy));
      expect(t.takeException(), isNull);
    });
  }
}
