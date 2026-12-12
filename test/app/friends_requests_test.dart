// T-046 friend requests UI and badge (written first). Texts from the ticket Design section. Fakes only.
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
import 'package:summit_tracker/app/shell.dart';
import 'package:summit_tracker/data/data.dart';
import 'package:summit_tracker/design/design.dart';
import 'package:summit_tracker/social/friends_remote.dart';
import 'package:summit_tracker/sync/sync.dart';

import '../sync/sync_fakes.dart';
import 'friends_fakes.dart';
import 'helpers.dart';

// FakeAuth uids: email sign-in and Google sign-in are the two accounts.
const _a = 'uid-email', _b = 'uid-google';

FriendEntry _friend(String n) => FakeFriendsRemote.entry(n, FriendState.friend);
FriendEntry _in(String n) => FakeFriendsRemote.entry(n, FriendState.incoming);
FriendEntry _out(String n) => FakeFriendsRemote.entry(n, FriendState.outgoing);

class _Rig {
  _Rig(this.db, this.auth, this.profile, this.friends, this.s, this.c);
  final AppDb db;
  final FakeAuth auth;
  final FakeProfileRemote profile;
  final FakeFriendsRemote friends;
  final AppServices s;
  final SyncController c;

  static Future<_Rig> open(
    WidgetTester t, {
    String? uid = _a,
    double scale = 1,
    bool shell = false,
    List<FriendEntry> entries = const [],
    void Function(FakeFriendsRemote f)? setup,
  }) async {
    t.view.physicalSize = Size(360, scale > 1 ? 640 : 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final db = AppDb.memory();
    final repo = DriftPlacesRepository(db);
    final auth = FakeAuth()..currentUserId = uid;
    final profile = FakeProfileRemote(auth);
    profile.profiles[_a] = FakeProfileRemote.profile(name: 'alice', age: true);
    profile.profiles[_b] = FakeProfileRemote.profile(name: 'bert', age: true);
    final friends = FakeFriendsRemote(auth)
      ..ownName = 'alice'
      ..lists[_a] = List.of(entries);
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
        home: shell
            ? const Shell(
                mapTab: SizedBox(),
                mountainsTab: SizedBox(),
                statsTab: SizedBox(),
                friendsTab: FriendsTab(),
                settingsTab: SizedBox(),
              )
            : const FriendsTab(),
      ),
    );
    await settle(t);
    return _Rig(db, auth, profile, friends, s, c);
  }

  int get badge => s.friendRequests.value;

  Future<void> close(WidgetTester t) async {
    c.dispose();
    await t.pumpWidget(const SizedBox());
    await closeDb(t, db);
  }
}

Finder _button(String label) => find.widgetWithText(AppButton, label);
bool _enabled(WidgetTester t, String label) => t.widget<AppButton>(_button(label)).onPressed != null;
final _field = find.byType(EditableText);
String _text(WidgetTester t) => t.widget<EditableText>(_field).controller.text;
Finder _inDialog(Finder f) => find.descendant(of: find.byType(GlassDialog), matching: f);
Finder _header(String name, int n) => find.textContaining(RegExp('^$name ?\\($n\\)\$'));

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pump();
  await t.tap(f);
  await settle(t);
  await t.pump(const Duration(milliseconds: 500)); // dialog open and close
  await settle(t);
}

Future<void> _type(WidgetTester t, String text) async {
  await t.enterText(_field, text);
  await settle(t);
}

Future<void> _send(WidgetTester t, String name) async {
  await _type(t, name);
  await _tap(t, _button('Send request'));
}

Future<void> _resume(WidgetTester t) async {
  for (final s in [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    t.binding.handleAppLifecycleStateChanged(s);
  }
  await settle(t);
}

void main() {
  setUpAll(loadAppFont);

  group('list', () {
    testWidgets('sections with counts, names and buttons; pending rows have no profile tap', (t) async {
      final r = await _Rig.open(t, entries: [_in('carol'), _out('dave'), _friend('erin')]);
      expect(find.text('@alice'), findsOneWidget);
      expect(find.text('Your friend list comes soon.'), findsNothing);
      expect(_header('Requests', 1), findsOneWidget);
      expect(find.text('Add a friend'), findsOneWidget);
      expect(_header('Sent', 1), findsOneWidget);
      expect(_header('Friends', 1), findsOneWidget);
      for (final s in ['@carol', '@dave', '@erin', 'Decline', 'Accept', 'Cancel', 'Remove']) {
        expect(find.text(s), findsOneWidget, reason: s);
      }
      // Order: requests, add, sent, friends.
      final y = [for (final s in ['@carol', 'Add a friend', '@dave', '@erin']) t.getTopLeft(find.text(s)).dy];
      expect(y, orderedEquals(List.of(y)..sort()));
      await t.tap(find.text('@carol'), warnIfMissed: false); // T-048: only friend rows open
      await t.pumpAndSettle();
      expect(find.byType(GlassDialog), findsNothing);
      expect(r.friends.calls, ['list $_a']);
      await r.close(t);
    });

    testWidgets('button semantics include the name; headers', (t) async {
      final h = t.ensureSemantics();
      final r = await _Rig.open(t, entries: [_in('carol'), _out('dave'), _friend('erin')]);
      for (final re in ['Accept.*carol', 'Decline.*carol', 'Cancel.*dave', 'Remove.*erin']) {
        expect(find.bySemanticsLabel(RegExp(re)), findsOneWidget, reason: re);
      }
      expect(t.getSemantics(find.text('Add a friend')).flagsCollection.isHeader, isTrue);
      h.dispose();
      await r.close(t);
    });

    testWidgets('empty: note, no Requests or Sent section', (t) async {
      final r = await _Rig.open(t);
      expect(find.text('No friends yet. Add one by username.'), findsOneWidget);
      expect(find.textContaining('Requests'), findsNothing);
      expect(find.textContaining(RegExp(r'^Sent')), findsNothing);
      expect(r.badge, 0);
      await r.close(t);
    });

    testWidgets('loading: note, add form usable', (t) async {
      final gate = Completer<void>();
      final r = await _Rig.open(t, setup: (f) => f.listGates[_a] = gate);
      expect(find.text('Loading friend list…'), findsOneWidget);
      expect(find.text('No friends yet. Add one by username.'), findsNothing);
      await _type(t, 'x_y');
      expect(_enabled(t, 'Send request'), isTrue);
      gate.complete();
      await settle(t);
      expect(find.text('Loading friend list…'), findsNothing);
      await r.close(t);
    });

    testWidgets('load fails: text and Try again', (t) async {
      final r = await _Rig.open(t, entries: [_friend('erin')], setup: (f) => f.failList = const SocketException('x'));
      expect(find.textContaining('Friend list did not load'), findsOneWidget);
      expect(find.text('@erin'), findsNothing);
      expect(find.text('No friends yet. Add one by username.'), findsNothing);
      r.friends.failList = null;
      await _tap(t, _button('Try again'));
      expect(find.text('@erin'), findsOneWidget);
      expect(find.textContaining('Friend list did not load'), findsNothing);
      await r.close(t);
    });

    testWidgets('resume reloads; old list stays while loading', (t) async {
      final r = await _Rig.open(t, entries: [_friend('erin')]);
      final gate = Completer<void>();
      r.friends.listGates[_a] = gate;
      r.friends.lists[_a]!.add(_in('carol'));
      await _resume(t);
      expect(r.friends.count('list'), 2);
      expect(find.text('@erin'), findsOneWidget);
      gate.complete();
      await settle(t);
      expect(find.text('@carol'), findsOneWidget);
      expect(r.badge, 1);
      await r.close(t);
    });
  });

  group('add', () {
    testWidgets('field: empty is off, lowercase, "@" removed, max 30, no suggestions', (t) async {
      final r = await _Rig.open(t);
      expect(find.text('Username'), findsOneWidget);
      expect(_enabled(t, 'Send request'), isFalse);
      await _type(t, '@Carol');
      expect(_text(t), 'carol');
      await _type(t, 'a' * 40);
      expect(_text(t), 'a' * 30);
      // Exact name only: typing calls no server search.
      expect(r.friends.calls, ['list $_a']);
      await r.close(t);
    });

    testWidgets('sent: message, field cleared, row under Sent; typing clears the message', (t) async {
      final r = await _Rig.open(t, setup: (f) => f.known.add('carol'));
      await _send(t, 'carol');
      expect(r.friends.calls, ['list $_a', 'send $_a carol', 'list $_a']);
      expect(find.text('Request sent to @carol.'), findsOneWidget);
      expect(_text(t), isEmpty);
      expect(_header('Sent', 1), findsOneWidget);
      expect(find.text('@carol'), findsOneWidget);
      await _type(t, 'd');
      expect(find.text('Request sent to @carol.'), findsNothing);
      await r.close(t);
    });

    testWidgets('reverse request: "You and @x are friends."', (t) async {
      final r = await _Rig.open(t, entries: [_in('carol')]);
      await _send(t, 'carol');
      expect(find.text('You and @carol are friends.'), findsOneWidget);
      expect(_header('Friends', 1), findsOneWidget);
      expect(find.text('Accept'), findsNothing);
      expect(r.badge, 0);
      await r.close(t);
    });

    testWidgets('keyboard send action sends', (t) async {
      final r = await _Rig.open(t, setup: (f) => f.known.add('carol'));
      await _type(t, 'carol');
      await t.testTextInput.receiveAction(TextInputAction.send);
      await settle(t);
      expect(r.friends.count('send'), 1);
      await r.close(t);
    });

    testWidgets('fixed error texts; the name stays; cleared on edit', (t) async {
      final r = await _Rig.open(t);
      Future<void> fails(String name, String message, [Object? error]) async {
        r.friends.failSend = error;
        await _send(t, name);
        expect(find.text(message), findsOneWidget, reason: name);
        expect(_text(t), name);
        await _type(t, '${name}x');
        expect(find.text(message), findsNothing, reason: 'cleared on edit: $name');
      }

      await fails('nobody', 'No user has that username.');
      await fails('alice', 'That is your own username.');
      await fails('carol', 'You reached 20 requests in 24 hours. Try again later.',
          FriendRequestException(FriendRequestError.limit));
      await fails('carol', AuthErrorText.offline, const SocketException('x'));
      await fails('carol', AuthErrorText.unknown, StateError('server text'));
      await r.close(t);
    });

    testWidgets('server says no username: profile reloads', (t) async {
      final r = await _Rig.open(t, setup: (f) => f.failSend = FriendRequestException(FriendRequestError.noUsername));
      r.profile.profiles[_a] = FakeProfileRemote.profile(age: true);
      await _send(t, 'carol');
      expect(find.text('Choose a username'), findsOneWidget);
      await r.close(t);
    });

    testWidgets('two taps while sending make one call', (t) async {
      final r = await _Rig.open(t, setup: (f) => f.actionGate = Completer<void>());
      await _type(t, 'carol');
      await t.ensureVisible(_button('Send request'));
      await t.pump();
      final at = t.getCenter(_button('Send request'));
      await t.tapAt(at);
      await settle(t);
      await t.tapAt(at);
      await settle(t);
      expect(r.friends.count('send'), 1);
      r.friends.actionGate!.complete();
      await settle(t);
      await r.close(t);
    });
  });

  group('rows', () {
    testWidgets('accept: moves to Friends, badge drops', (t) async {
      final r = await _Rig.open(t, entries: [_in('carol')]);
      expect(r.badge, 1);
      await _tap(t, find.text('Accept'));
      expect(r.friends.calls, contains('accept $_a id-carol'));
      expect(_header('Friends', 1), findsOneWidget);
      expect(find.textContaining('Requests'), findsNothing);
      expect(r.badge, 0);
      await r.close(t);
    });

    for (final (label, entry) in [('Decline', _in('carol')), ('Cancel', _out('carol'))]) {
      testWidgets('$label: removes the row, no dialog', (t) async {
        final r = await _Rig.open(t, entries: [entry]);
        await _tap(t, find.text(label));
        expect(r.friends.calls, contains('remove $_a id-carol'));
        expect(find.byType(GlassDialog), findsNothing);
        expect(find.text('@carol'), findsNothing);
        expect(r.badge, 0);
        await r.close(t);
      });
    }

    testWidgets('remove: dialog, Cancel first and focused, then Remove', (t) async {
      final r = await _Rig.open(t, entries: [_friend('erin')]);
      await _tap(t, find.text('Remove'));
      expect(_inDialog(find.text('Remove @erin?')), findsOneWidget);
      expect(_inDialog(find.text('Remove cuts access at once. To be friends again, send a new request.')), findsOneWidget);
      final cancel = t.widget<AppButton>(_inDialog(_button('Cancel')));
      expect(cancel.autofocus, isTrue);
      expect(cancel.variant, AppButtonVariant.secondary);
      expect(t.widget<AppButton>(_inDialog(_button('Remove'))).variant, AppButtonVariant.destructive);
      await _tap(t, _inDialog(find.text('Cancel')));
      expect(r.friends.count('remove'), 0);
      expect(find.text('@erin'), findsOneWidget);
      await _tap(t, find.text('Remove'));
      await _tap(t, _inDialog(find.text('Remove')));
      expect(r.friends.calls, contains('remove $_a id-erin'));
      expect(find.text('@erin'), findsNothing);
      expect(find.text('No friends yet. Add one by username.'), findsOneWidget);
      await r.close(t);
    });

    testWidgets('account switch with the dialog open removes nothing', (t) async {
      final r = await _Rig.open(t, entries: [_friend('erin')]);
      await _tap(t, find.text('Remove'));
      await r.auth.signInGoogle();
      await settle(t);
      if (_inDialog(find.text('Remove')).evaluate().isNotEmpty) await _tap(t, _inDialog(find.text('Remove')));
      expect(r.friends.count('remove'), 0);
      await r.close(t);
    });

    testWidgets('one busy row: other row taps are ignored', (t) async {
      final r = await _Rig.open(t, entries: [_in('carol'), _in('dan')], setup: (f) => f.actionGate = Completer<void>());
      await _tap(t, find.text('Accept').first);
      await _tap(t, find.text('Decline').at(1));
      expect(r.friends.count('accept'), 1);
      expect(r.friends.count('remove'), 0);
      r.friends.actionGate!.complete();
      await settle(t);
      await r.close(t);
    });

    testWidgets('action fails: error text, row stays', (t) async {
      final r = await _Rig.open(t, entries: [_in('carol')], setup: (f) => f.failAccept = const SocketException('x'));
      await _tap(t, find.text('Accept'));
      expect(find.text(AuthErrorText.offline), findsOneWidget);
      expect(find.text('@carol'), findsOneWidget);
      expect(t.getTopLeft(find.text(AuthErrorText.offline)).dy, greaterThan(t.getTopLeft(find.text('@carol')).dy));
      expect(r.badge, 1);
      await r.close(t);
    });

    testWidgets('request gone on accept: reload, no message', (t) async {
      final r = await _Rig.open(t, entries: [_in('carol')]);
      r.friends.lists[_a]!.clear(); // the other side cancelled
      await _tap(t, find.text('Accept'));
      expect(find.text('@carol'), findsNothing);
      expect(find.text('No user has that username.'), findsNothing);
      expect(find.text(AuthErrorText.unknown), findsNothing);
      expect(r.badge, 0);
      await r.close(t);
    });
  });

  group('account', () {
    testWidgets('sign out: badge 0 and no names; next account sees only its list', (t) async {
      final r = await _Rig.open(t, entries: [_in('carol'), _friend('erin')]);
      expect(r.badge, 1);
      await r.auth.signOut();
      await settle(t);
      expect(r.badge, 0);
      expect(find.textContaining('carol'), findsNothing);
      expect(find.textContaining('erin'), findsNothing);
      await r.auth.signInGoogle();
      await settle(t);
      expect(find.textContaining('erin'), findsNothing);
      expect(r.friends.calls, contains('list $_b'));
      expect(r.badge, 0);
      await r.close(t);
    });

    testWidgets('a late list of the previous user is dropped', (t) async {
      final gate = Completer<void>();
      final r = await _Rig.open(t, entries: [_in('carol')], setup: (f) => f.listGates[_a] = gate);
      await r.auth.signInGoogle();
      await settle(t);
      gate.complete();
      await settle(t);
      expect(find.textContaining('carol'), findsNothing);
      expect(r.badge, 0);
      await r.close(t);
    });

    testWidgets('no list call before the username is set', (t) async {
      final r = await _Rig.open(t, uid: null);
      r.profile.profiles[_a] = FakeProfileRemote.profile(age: true);
      await r.auth.signInEmail('', '');
      await settle(t);
      expect(find.text('Choose a username'), findsOneWidget);
      expect(r.friends.calls, isEmpty);
      await r.close(t);
    });
  });

  for (final (name, entries) in [
    ('empty', <FriendEntry>[]),
    ('full, 30 chars', [_in('w' * 30), _out('m' * 30), _friend('q' * 30)]),
  ]) {
    testWidgets('200% text at 360 dp, no overflow: $name', (t) async {
      final r = await _Rig.open(t, scale: 2, entries: entries);
      expect(find.byType(GlassCard), findsOneWidget);
      expect(t.takeException(), isNull);
      await r.close(t);
    });
  }

  group('badge', () {
    testWidgets('shell: loaded at startup on the map tab; follows sign-out and sign-in', (t) async {
      final h = t.ensureSemantics();
      final r = await _Rig.open(t, shell: true, entries: [_in('carol'), _in('dan'), _out('dave'), _friend('erin')]);
      expect(r.badge, 2); // pending incoming only
      expect(find.bySemanticsLabel('Friends, tab 4 of 5, 2 new friend requests'), findsOneWidget);
      await r.auth.signOut();
      await settle(t);
      expect(find.bySemanticsLabel('Friends, tab 4 of 5'), findsOneWidget);
      await r.auth.signInEmail('', '');
      await settle(t);
      expect(find.bySemanticsLabel('Friends, tab 4 of 5, 2 new friend requests'), findsOneWidget);
      h.dispose();
      await r.close(t);
    });

    testWidgets('shell: opening the Friends tab again reloads the list', (t) async {
      final r = await _Rig.open(t, shell: true);
      expect(r.friends.count('list'), 1);
      r.friends.lists[_a]!.add(_in('carol'));
      await t.tap(find.text('Friends'));
      await settle(t);
      expect(r.friends.count('list'), 2);
      expect(r.badge, 1);
      await r.close(t);
    });

    for (final (count, shown, label) in [
      (0, null, 'Friends, tab 4 of 5'),
      (1, '1', 'Friends, tab 4 of 5, 1 new friend request'),
      (9, '9', 'Friends, tab 4 of 5, 9 new friend requests'),
      (12, '9+', 'Friends, tab 4 of 5, 12 new friend requests'),
    ]) {
      testWidgets('pill: $count requests', (t) async {
        final h = t.ensureSemantics();
        small(t);
        await t.pumpWidget(app(
          Scaffold(body: Center(child: BottomPill(index: 0, onChanged: (_) {}, badges: {3: count}))),
          scale: 2,
        ));
        expect(t.takeException(), isNull);
        expect(find.bySemanticsLabel(label), findsOneWidget);
        expect(find.textContaining(RegExp(r'^[0-9]+\+?$')), shown == null ? findsNothing : findsOneWidget);
        if (shown != null) expect(find.text(shown), findsOneWidget);
        h.dispose();
      });
    }
  });
}
