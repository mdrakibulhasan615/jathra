import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/app/settings/settings_tab_view.dart';

import 'helpers.dart';

void main() {
  setUpAll(loadAppFont);

  group('settings: export and delete account rows', () {
    Future<List<String>> pump(
      WidgetTester t, {
      bool signedIn = false,
      bool exporting = false,
      bool deletingAccount = false,
      double scale = 1,
    }) async {
      small(t);
      final calls = <String>[];
      await t.pumpWidget(
        app(
          SettingsTabView(
            includeTerritories: false,
            onIncludeTerritories: (_) {},
            onBulkAdd: () {},
            onCredits: () {},
            onDeleteAll: () {},
            accountEmail: signedIn ? 'ana@example.com' : null,
            onSignIn: signedIn ? null : () {},
            onSignOut: signedIn ? () {} : null,
            onExport: () => calls.add('export'),
            exporting: exporting,
            onDeleteAccount: signedIn ? () => calls.add('delete-account') : null,
            deletingAccount: deletingAccount,
          ),
          scale: scale,
        ),
      );
      return calls;
    }

    Future<void> tapKey(WidgetTester t, String key) async {
      await t.ensureVisible(find.byKey(Key(key)));
      await t.tap(find.byKey(Key(key)));
    }

    testWidgets('guest: export row, no delete account row', (t) async {
      final calls = await pump(t);
      expect(find.byKey(const Key('account-delete')), findsNothing);
      await tapKey(t, 'settings-export');
      expect(calls, ['export']);
    });

    testWidgets('signed in: both rows, callbacks fire', (t) async {
      final calls = await pump(t, signedIn: true);
      await tapKey(t, 'account-delete');
      await tapKey(t, 'settings-export');
      expect(calls, ['delete-account', 'export']);
    });

    testWidgets('busy: rows ignore taps', (t) async {
      final calls = await pump(t, signedIn: true, exporting: true, deletingAccount: true);
      await tapKey(t, 'account-delete');
      await tapKey(t, 'settings-export');
      expect(calls, isEmpty);
      expect(find.bySemanticsLabel('Working'), findsNWidgets(2));
    });

    testWidgets('360x640, 200% text: no overflow, 48 dp targets', (t) async {
      await pump(t, signedIn: true, scale: 2);
      await t.drag(find.byType(SingleChildScrollView).first, const Offset(0, -4000));
      await t.pump();
      expect(t.takeException(), isNull);
      await expectTargets(t);
    });
  });

  group('delete-account dialog', () {
    Future<List<bool>> open(WidgetTester t, {double scale = 1}) async {
      small(t);
      final out = <bool>[];
      await t.pumpWidget(
        app(
          Builder(
            builder: (c) => TextButton(
              onPressed: () async => out.add(await confirmDeleteAccount(c)),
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

    testWidgets('shows the subscription sentence', (t) async {
      await open(t);
      final note = t.widget<Text>(find.byKey(const Key('delete-account-subscription-note')));
      expect(
        note.data,
        contains('Deleting your account does not cancel a store subscription. Cancel it in Google Play.'),
      );
    });

    testWidgets('Cancel returns false', (t) async {
      final out = await open(t);
      await t.tap(find.text('Cancel'));
      await t.pumpAndSettle();
      expect(out, [false]);
    });

    testWidgets('Delete account returns true', (t) async {
      final out = await open(t);
      await t.tap(find.byKey(const Key('delete-account-confirm')));
      await t.pumpAndSettle();
      expect(out, [true]);
    });

    testWidgets('200% text: no overflow', (t) async {
      await open(t, scale: 2);
      expect(t.takeException(), isNull);
    });
  });
}
