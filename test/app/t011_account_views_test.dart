import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/app/account/account_views.dart';
import 'package:summit_tracker/app/backup/backup_banner.dart';
import 'package:summit_tracker/app/settings/settings_tab_view.dart';
import 'package:summit_tracker/design/design.dart';

import 'helpers.dart';

Widget _signIn({
  SignInAction? busy,
  String? error,
  VoidCallback? onGoogle,
  void Function(String, String)? onIn,
  void Function(String, String)? onUp,
}) =>
    Scaffold(
      body: SignInView(
        busy: busy,
        errorText: error,
        onGoogle: onGoogle ?? () {},
        onEmailSignIn: onIn ?? (_, _) {},
        onEmailSignUp: onUp ?? (_, _) {},
      ),
    );

SettingsTabView _settings({String? email, SyncStatus sync = SyncStatus.synced, VoidCallback? onSignIn, VoidCallback? onSignOut}) =>
    SettingsTabView(
      includeTerritories: false,
      onIncludeTerritories: (_) {},
      onBulkAdd: () {},
      onCredits: () {},
      onDeleteAll: () {},
      accountEmail: email,
      syncStatus: sync,
      onSignIn: onSignIn,
      onSignOut: onSignOut,
    );

void main() {
  setUpAll(loadAppFont);

  group('SignInView', () {
    testWidgets('sign in and create account pass email and password', (t) async {
      final calls = <String>[];
      await t.pumpWidget(app(_signIn(onIn: (e, p) => calls.add('in $e $p'), onUp: (e, p) => calls.add('up $e $p'))));
      await t.enterText(find.byKey(const Key('sign-in-email')), ' a@b.co ');
      await t.enterText(find.byKey(const Key('sign-in-password')), 'longenough');
      await t.tap(find.byKey(const Key('sign-in-submit')));
      await t.tap(find.byKey(const Key('sign-in-create')));
      expect(calls, ['in a@b.co longenough', 'up a@b.co longenough']);
    });

    testWidgets('local checks: empty fields, short password only on create', (t) async {
      final calls = <String>[];
      await t.pumpWidget(app(_signIn(onIn: (e, _) => calls.add('in'), onUp: (e, _) => calls.add('up'))));
      await t.tap(find.byKey(const Key('sign-in-submit')));
      await t.pump();
      expect(find.text(AuthErrorText.missing), findsOneWidget);
      await t.enterText(find.byKey(const Key('sign-in-email')), 'a@b.co');
      await t.enterText(find.byKey(const Key('sign-in-password')), 'short');
      await t.tap(find.byKey(const Key('sign-in-create')));
      await t.pump();
      expect(find.text(AuthErrorText.weakPassword), findsOneWidget);
      await t.tap(find.byKey(const Key('sign-in-submit'))); // a short password may still sign in
      await t.pump();
      expect(find.byKey(const Key('sign-in-error')), findsNothing);
      expect(calls, ['in']);
    });

    testWidgets('error text from the caller shows in a live region', (t) async {
      await t.pumpWidget(app(_signIn(error: AuthErrorText.wrongCredentials)));
      expect(find.text(AuthErrorText.wrongCredentials), findsOneWidget);
      final live = find.ancestor(of: find.byKey(const Key('sign-in-error')), matching: find.byType(Semantics)).first;
      expect(t.widget<Semantics>(live).properties.liveRegion, isTrue);
    });

    testWidgets('busy: the pressed button loads, the others ignore taps', (t) async {
      var google = 0;
      await t.pumpWidget(app(_signIn(busy: SignInAction.signIn, onGoogle: () => google++)));
      expect(t.getSemantics(find.byKey(const Key('sign-in-submit'))).label, 'Sign in, loading');
      await t.tap(find.byKey(const Key('sign-in-google')));
      expect(google, 0);
    });

    testWidgets('show password toggles the label; 200% text fits; targets 48 dp', (t) async {
      small(t);
      await t.pumpWidget(app(_signIn(error: AuthErrorText.offline), scale: 2));
      expect(t.takeException(), isNull);
      expect(find.bySemanticsLabel('Show password'), findsOneWidget);
      await t.tap(find.byKey(const Key('sign-in-show-password')));
      await t.pump();
      expect(find.bySemanticsLabel('Hide password'), findsOneWidget);
      await expectTargets(t);
    });
  });

  group('Settings account section', () {
    testWidgets('hidden without account props (old callers)', (t) async {
      await t.pumpWidget(app(_settings()));
      expect(find.text('ACCOUNT'), findsNothing);
    });

    testWidgets('signed out: the sign-in row', (t) async {
      var taps = 0;
      await t.pumpWidget(app(_settings(onSignIn: () => taps++)));
      await t.tap(find.byKey(const Key('account-sign-in')));
      expect(taps, 1);
    });

    testWidgets('signed in: email, sync status, sign out', (t) async {
      var out = 0;
      await t.pumpWidget(app(_settings(email: 'ana@example.com', sync: SyncStatus.offline, onSignOut: () => out++)));
      expect(find.text('ana@example.com'), findsOneWidget);
      expect(find.text('Offline, will sync later'), findsOneWidget);
      await t.tap(find.byKey(const Key('account-sign-out')));
      expect(out, 1);
    });
  });

  group('Dialogs', () {
    Future<BuildContext> open(WidgetTester t) async {
      await t.pumpWidget(app(const Scaffold(body: SizedBox.expand())));
      return t.element(find.byType(SizedBox).last);
    }

    testWidgets('sign-out with unsynced changes warns; Cancel has the focus', (t) async {
      final c = await open(t);
      final r = confirmSignOut(c, unsynced: 3);
      await t.pumpAndSettle();
      expect(find.text('You have 3 changes not synced. Sign out anyway? They will be lost on this phone.'), findsOneWidget);
      expect(Focus.of(t.element(find.text('Cancel'))).hasFocus, isTrue);
      await t.tap(find.byKey(const Key('sign-out-confirm')));
      await t.pumpAndSettle();
      expect(await r, isTrue);
    });

    testWidgets('sign-out when synced: the plain text; Cancel gives false', (t) async {
      final c = await open(t);
      final r = confirmSignOut(c, unsynced: 0);
      await t.pumpAndSettle();
      expect(find.textContaining('All your changes are synced'), findsOneWidget);
      await t.tap(find.text('Cancel'));
      await t.pumpAndSettle();
      expect(await r, isFalse);
    });

    testWidgets('owner mismatch: one OK action closes the dialog', (t) async {
      final c = await open(t);
      var done = false;
      unawaited(askOwnerMismatch(c).then((_) => done = true));
      await t.pumpAndSettle();
      expect(find.textContaining('sign in with the other account first, then sign out'), findsOneWidget);
      expect(find.byType(AppButton), findsOneWidget);
      await t.tap(find.byKey(const Key('owner-ok')));
      await t.pumpAndSettle();
      expect(done, isTrue);
    });
  });

  testWidgets('BackupBanner: back up is on with onBackUp', (t) async {
    var taps = 0;
    await t.pumpWidget(app(Scaffold(body: BackupBanner(entries: 10, onNotNow: () {}, onBackUp: () => taps++))));
    await t.pumpAndSettle();
    expect(find.text('Coming soon'), findsNothing);
    await t.tap(find.byKey(const Key('backup-back-up')));
    expect(taps, 1);
  });
}
