// T-047 block, report, unblock, suspended UI (written first). Texts from the ticket Design section. Fakes only.
import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/app/account/account_views.dart';
import 'package:summit_tracker/app/account/sync_controller.dart';
import 'package:summit_tracker/app/app_scope.dart';
import 'package:summit_tracker/app/bootstrap.dart';
import 'package:summit_tracker/app/friends/friends_tab.dart';
import 'package:summit_tracker/app/settings/settings_service.dart';
import 'package:summit_tracker/app/support.dart';
import 'package:summit_tracker/data/data.dart';
import 'package:summit_tracker/design/design.dart';
import 'package:summit_tracker/social/friends_remote.dart';
import 'package:summit_tracker/sync/sync.dart';

import '../sync/sync_fakes.dart';
import 'friends_fakes.dart';
import 'helpers.dart';

const _a = 'uid-email';

FriendEntry _friend(String n) => FakeFriendsRemote.entry(n, FriendState.friend);
FriendEntry _in(String n) => FakeFriendsRemote.entry(n, FriendState.incoming);
FriendEntry _out(String n) => FakeFriendsRemote.entry(n, FriendState.outgoing);

class _Rig {
  _Rig(this.db, this.auth, this.friends, this.c);
  final AppDb db;
  final FakeAuth auth;
  final FakeFriendsRemote friends;
  final SyncController c;

  static Future<_Rig> open(
    WidgetTester t, {
    double scale = 1,
    List<FriendEntry> entries = const [],
    List<BlockedUser> blocks = const [],
    void Function(FakeFriendsRemote f)? setup,
  }) async {
    t.view.physicalSize = Size(360, scale > 1 ? 640 : 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final db = AppDb.memory();
    final repo = DriftPlacesRepository(db);
    final auth = FakeAuth()..currentUserId = _a;
    final profile = FakeProfileRemote(auth);
    profile.profiles[_a] = FakeProfileRemote.profile(name: 'alice', age: true);
    final friends = FakeFriendsRemote(auth)
      ..ownName = 'alice'
      ..lists[_a] = List.of(entries)
      ..blocks[_a] = List.of(blocks);
    setup?.call(friends);
    final c = SyncController(auth: auth, sync: SyncService(repo, FakeRemote(), db), repo: repo)..start();
    final s = AppServices(
      db: db,
      repo: repo,
      guest: GuestService(db),
      settings: SettingsService(db),
      countryNames: testNames,
      account: c,
      profileRemote: profile,
      friendsRemote: friends,
    );
    await t.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        builder: (ctx, w) => MediaQuery(
          data: MediaQuery.of(ctx).copyWith(textScaler: TextScaler.linear(scale), disableAnimations: true),
          child: AppScope(services: s, child: w!),
        ),
        home: const FriendsTab(),
      ),
    );
    await settle(t);
    return _Rig(db, auth, friends, c);
  }

  Future<void> close(WidgetTester t) async {
    c.dispose();
    await t.pumpWidget(const SizedBox());
    await closeDb(t, db);
  }
}

Finder _button(String label) => find.widgetWithText(AppButton, label);
Finder _inDialog(Finder f) => find.descendant(of: find.byType(GlassDialog), matching: f);
AppButton _dialogButton(WidgetTester t, String label) => t.widget<AppButton>(_inDialog(_button(label)));
final _note = _inDialog(find.byType(EditableText));
Finder _more(String name) => find.byKey(Key('friend-more-id-$name'));
Finder _header(String name, int n) => find.textContaining(RegExp('^$name ?\\($n\\)\$'));

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pump();
  await t.tap(f);
  await settle(t);
  await t.pump(const Duration(milliseconds: 500)); // sheet and dialog open and close
  await settle(t);
}

/// More button, then the sheet row, then the dialog is open.
Future<void> _open(WidgetTester t, String name, String action) async {
  await _tap(t, _more(name));
  await _tap(t, find.text('$action @$name'));
}

Future<void> _report(WidgetTester t, String name, {String reason = 'Spam'}) async {
  await _open(t, name, 'Report');
  await _tap(t, _inDialog(find.text(reason)));
  await _tap(t, _inDialog(_button('Report and block')));
}

Future<void> _send(WidgetTester t, String name) async {
  await t.ensureVisible(find.byType(EditableText));
  await t.enterText(find.byType(EditableText), name);
  await settle(t);
  await _tap(t, _button('Send request'));
}

void main() {
  setUpAll(loadAppFont);

  group('more and sheet', () {
    testWidgets('every row has a 48 dp More button with the name; sheet has Block and Report', (t) async {
      final h = t.ensureSemantics();
      final r = await _Rig.open(t, entries: [_in('carol'), _out('dave'), _friend('erin')]);
      for (final n in ['carol', 'dave', 'erin']) {
        expect(_more(n), findsOneWidget, reason: n);
        expect(t.getSize(_more(n)).height, greaterThanOrEqualTo(48));
        expect(find.bySemanticsLabel('More options for @$n'), findsOneWidget);
      }
      await _tap(t, _more('erin'));
      for (final s in ['Block @erin', 'You will not see each other.', 'Report @erin', 'Report and block this user.']) {
        expect(find.text(s), findsOneWidget, reason: s);
      }
      expect(r.friends.count('block'), 0);
      h.dispose();
      await r.close(t);
    });
  });

  group('block', () {
    testWidgets('dialog: Cancel first and focused; Cancel does nothing; Block removes the row', (t) async {
      final r = await _Rig.open(t, entries: [_friend('erin')]);
      expect(find.textContaining('Blocked'), findsNothing);
      await _open(t, 'erin', 'Block');
      expect(_inDialog(find.text('Block @erin?')), findsOneWidget);
      expect(
        _inDialog(find.text('You will not see each other or send requests. You are no longer friends. '
            'Unblock does not restore the friendship.')),
        findsOneWidget,
      );
      expect(_dialogButton(t, 'Cancel').autofocus, isTrue);
      expect(_dialogButton(t, 'Block').variant, AppButtonVariant.destructive);
      await _tap(t, _inDialog(find.text('Cancel')));
      expect(r.friends.count('block '), 0);

      await _open(t, 'erin', 'Block');
      await _tap(t, _inDialog(_button('Block')));
      expect(r.friends.calls, contains('block $_a id-erin'));
      expect(find.text('Blocked @erin.'), findsOneWidget);
      expect(_header('Friends', 0), findsOneWidget);
      expect(_header('Blocked', 1), findsOneWidget);
      expect(find.text('@erin'), findsOneWidget); // in the Blocked section only
      await r.close(t);
    });

    testWidgets('account switch with the dialog open blocks nothing', (t) async {
      final r = await _Rig.open(t, entries: [_friend('erin')]);
      await _open(t, 'erin', 'Block');
      await r.auth.signInGoogle();
      await settle(t);
      if (_inDialog(_button('Block')).evaluate().isNotEmpty) await _tap(t, _inDialog(_button('Block')));
      expect(r.friends.count('block '), 0);
      await r.close(t);
    });

    testWidgets('block fails: error text, row stays', (t) async {
      final r = await _Rig.open(t, entries: [_friend('erin')], setup: (f) => f.failBlock = const SocketException('x'));
      await _open(t, 'erin', 'Block');
      await _tap(t, _inDialog(_button('Block')));
      expect(find.text(AuthErrorText.offline), findsOneWidget);
      expect(_more('erin'), findsOneWidget);
      await r.close(t);
    });
  });

  group('report', () {
    testWidgets('dialog: reasons, note limit 500, button off until a reason', (t) async {
      final r = await _Rig.open(t, entries: [_friend('erin')]);
      await _open(t, 'erin', 'Report');
      for (final s in [
        'Report @erin',
        'This user is also blocked.',
        'Spam',
        'Harassment',
        'Inappropriate content',
        'Other',
        'Note (optional)',
        'Up to 500 characters',
      ]) {
        expect(_inDialog(find.text(s)), findsOneWidget, reason: s);
      }
      expect(_dialogButton(t, 'Cancel').autofocus, isTrue);
      expect(_dialogButton(t, 'Report and block').variant, AppButtonVariant.destructive);
      expect(_dialogButton(t, 'Report and block').onPressed, isNull);
      await t.enterText(_note, 'x' * 600);
      await settle(t);
      expect(t.widget<EditableText>(_note).controller.text, hasLength(500));
      await t.enterText(_note, '');
      await t.enterText(_note, '\u{1F468}\u200D\u{1F469}' * 200); // 3 code points, 1 cluster
      await settle(t);
      expect(t.widget<EditableText>(_note).controller.text.runes, hasLength(500));
      await _tap(t, _inDialog(find.text('Other')));
      expect(_dialogButton(t, 'Report and block').onPressed, isNotNull);
      await _tap(t, _inDialog(find.text('Cancel')));
      expect(r.friends.count('report'), 0);
      await r.close(t);
    });

    testWidgets('sends reason and note; success text; user is blocked', (t) async {
      final r = await _Rig.open(t, entries: [_friend('erin')]);
      await _open(t, 'erin', 'Report');
      await _tap(t, _inDialog(find.text('Harassment')));
      await t.enterText(_note, 'rude');
      await settle(t);
      await _tap(t, _inDialog(_button('Report and block')));
      expect(r.friends.calls, contains('report $_a id-erin harassment rude'));
      expect(find.byType(GlassDialog), findsNothing);
      expect(find.text('Report sent. @erin is blocked.'), findsOneWidget);
      expect(_header('Blocked', 1), findsOneWidget);
      expect(_header('Friends', 0), findsOneWidget);
      await r.close(t);
    });

    testWidgets('errors keep the dialog and the input', (t) async {
      final r = await _Rig.open(t, entries: [_friend('erin')]);
      await _open(t, 'erin', 'Report');
      await _tap(t, _inDialog(find.text('Spam')));
      await t.enterText(_note, 'keep me');
      await settle(t);
      for (final (error, text) in [
        (const FriendRequestException(FriendRequestError.reportLimit),
            'You sent many reports today. Try again tomorrow.'),
        (const FriendRequestException(FriendRequestError.notFound), 'No user has that username.'),
        (const SocketException('x'), AuthErrorText.offline),
        (StateError('server text'), AuthErrorText.unknown),
      ]) {
        r.friends.failReport = error;
        await _tap(t, _inDialog(_button('Report and block')));
        expect(_inDialog(find.text(text)), findsOneWidget, reason: text);
        expect(t.widget<EditableText>(_note).controller.text, 'keep me');
      }
      await r.close(t);
    });

    testWidgets('busy: Cancel off, Back keeps the dialog, one call', (t) async {
      final r = await _Rig.open(t, entries: [_friend('erin')], setup: (f) => f.actionGate = Completer<void>());
      await _report(t, 'erin');
      expect(_dialogButton(t, 'Cancel').onPressed, isNull);
      expect(_dialogButton(t, 'Report and block').loading, isTrue);
      await t.binding.handlePopRoute();
      await settle(t);
      expect(find.byType(GlassDialog), findsOneWidget);
      expect(r.friends.count('report'), 1);
      r.friends.actionGate!.complete();
      await settle(t);
      await t.pump(const Duration(milliseconds: 500));
      expect(find.byType(GlassDialog), findsNothing);
      await r.close(t);
    });

    testWidgets('200% text at 360 dp with the keyboard: no overflow, button reachable', (t) async {
      final r = await _Rig.open(t, scale: 2, entries: [_friend('w' * 30)]);
      await _open(t, 'w' * 30, 'Report');
      t.view.viewInsets = const FakeViewPadding(bottom: 280);
      await settle(t);
      expect(t.takeException(), isNull);
      await _tap(t, _inDialog(find.text('Spam')));
      await _tap(t, _inDialog(_button('Report and block')));
      expect(r.friends.count('report'), 1);
      await r.close(t);
    });
  });

  group('blocked section', () {
    testWidgets('names, nameless user, unblock without dialog, hidden when empty', (t) async {
      final h = t.ensureSemantics();
      final r = await _Rig.open(t, blocks: const [BlockedUser('id-mallory', 'mallory'), BlockedUser('id-gone', null)]);
      expect(_header('Blocked', 2), findsOneWidget);
      expect(find.text('@mallory'), findsOneWidget);
      expect(find.text('User without a username'), findsOneWidget);
      expect(find.bySemanticsLabel('Unblock user without a username'), findsOneWidget);
      await _tap(t, find.bySemanticsLabel('Unblock @mallory'));
      expect(r.friends.calls, contains('unblock $_a id-mallory'));
      expect(find.byType(GlassDialog), findsNothing);
      expect(find.text('Unblocked @mallory.'), findsOneWidget);
      expect(find.text('@mallory'), findsNothing);
      await _tap(t, _button('Unblock'));
      expect(find.textContaining(RegExp(r'^Blocked ?\(')), findsNothing);
      h.dispose();
      await r.close(t);
    });

    testWidgets('200% text at 360 dp, no overflow', (t) async {
      final r = await _Rig.open(t, scale: 2, entries: [_in('w' * 30)], blocks: [BlockedUser('id-q', 'q' * 30)]);
      expect(t.takeException(), isNull);
      await r.close(t);
    });
  });

  group('suspended', () {
    final text = 'Your account is suspended. Contact $supportEmail.';
    const error = FriendRequestException(FriendRequestError.suspended);

    testWidgets('send: status line, name stays', (t) async {
      final r = await _Rig.open(t, setup: (f) => f.failSend = error);
      await _send(t, 'carol');
      expect(find.text(text), findsOneWidget);
      expect(t.widget<EditableText>(find.byType(EditableText)).controller.text, 'carol');
      await r.close(t);
    });

    testWidgets('accept: row error, not a silent reload', (t) async {
      final r = await _Rig.open(t, entries: [_in('carol')], setup: (f) => f.failAccept = error);
      await _tap(t, find.text('Accept'));
      expect(find.text(text), findsOneWidget);
      expect(find.text('@carol'), findsOneWidget);
      await r.close(t);
    });
  });
}
