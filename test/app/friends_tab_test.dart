// T-045 Friends tab (written first): each state, account switch, 5-tab pill. Fakes only.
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
import 'package:summit_tracker/sync/sync.dart';

import '../sync/sync_fakes.dart';
import 'friends_fakes.dart';
import 'helpers.dart';

// FakeAuth uids: email sign-in and Google sign-in are the two accounts.
const _a = 'uid-email', _b = 'uid-google';

class _Rig {
  _Rig(this.db, this.auth, this.remote, this.c);
  final AppDb db;
  final FakeAuth auth;
  final FakeProfileRemote remote;
  final SyncController? c;

  static Future<_Rig> open(
    WidgetTester t, {
    String? uid = _a,
    bool config = true,
    double scale = 1,
    void Function(FakeProfileRemote r)? setup,
  }) async {
    t.view.physicalSize = Size(360, scale > 1 ? 640 : 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final db = AppDb.memory();
    final repo = DriftPlacesRepository(db);
    final auth = FakeAuth()..currentUserId = uid;
    final remote = FakeProfileRemote(auth);
    setup?.call(remote);
    final c = config ? SyncController(auth: auth, sync: SyncService(repo, FakeRemote(), db), repo: repo) : null;
    c?.start();
    final s = AppServices(
      db: db,
      repo: repo,
      guest: GuestService(db),
      settings: SettingsService(db),
      countryNames: testNames,
      account: c,
      profileRemote: config ? remote : null,
      friendsRemote: config ? FakeFriendsRemote(auth) : null,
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
    return _Rig(db, auth, remote, c);
  }

  Future<void> close(WidgetTester t) async {
    c?.dispose();
    await t.pumpWidget(const SizedBox());
    await closeDb(t, db);
  }
}

Finder _button(String label) => find.widgetWithText(AppButton, label);
bool _enabled(WidgetTester t, String label) => t.widget<AppButton>(_button(label)).onPressed != null;
final _field = find.byType(EditableText);
String _text(WidgetTester t) => t.widget<EditableText>(_field).controller.text;

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pump();
  await t.tap(f);
  await settle(t);
}

Future<void> _type(WidgetTester t, String text) async {
  await t.enterText(_field, text);
  await settle(t);
}

void _needName(FakeProfileRemote r) => r.profiles[_a] = FakeProfileRemote.profile(age: true);
void _named(FakeProfileRemote r) => r.profiles[_a] = FakeProfileRemote.profile(name: 'alice', age: true);

void main() {
  setUpAll(loadAppFont);

  testWidgets('no config: fixed text, no button, no load', (t) async {
    final r = await _Rig.open(t, uid: null, config: false);
    expect(find.text('Friends'), findsOneWidget);
    expect(find.text('Friends is not available in this version.'), findsOneWidget);
    expect(find.byType(AppButton), findsNothing);
    expect(r.remote.calls, isEmpty);
    await r.close(t);
  });

  testWidgets('guest: sign-in prompt, no load, Sign in opens the sheet', (t) async {
    final r = await _Rig.open(t, uid: null);
    expect(find.text('Add your friends'), findsOneWidget);
    expect(find.text('Sign in to choose a username and add friends.'), findsOneWidget);
    expect(r.remote.calls, isEmpty);
    await t.tap(_button('Sign in'));
    await t.pumpAndSettle();
    expect(find.byType(SignInView), findsOneWidget);
    await r.close(t);
  });

  testWidgets('loading state', (t) async {
    final gate = Completer<void>();
    final r = await _Rig.open(t, setup: (x) => x.loadGates[_a] = gate);
    expect(find.text('Loading friends…'), findsOneWidget);
    expect(find.byType(CheckboxListTile), findsNothing);
    expect(_field, findsNothing);
    gate.complete();
    await settle(t);
    expect(find.text('Loading friends…'), findsNothing);
    await r.close(t);
  });

  testWidgets('load fails: offline state, Try again loads again', (t) async {
    final r = await _Rig.open(t, setup: (x) {
      _named(x);
      x.failLoad = const SocketException('x');
    });
    expect(find.text('Friends did not load'), findsOneWidget);
    expect(find.text('Check the internet and try again.'), findsOneWidget);
    expect(find.textContaining('@'), findsNothing);
    r.remote.failLoad = null;
    await _tap(t, _button('Try again'));
    expect(find.text('@alice'), findsOneWidget);
    await r.close(t);
  });

  testWidgets('age: Continue off until the box is checked, stored before the username step', (t) async {
    final h = t.ensureSemantics();
    final r = await _Rig.open(t);
    expect(find.text('Before you add friends'), findsOneWidget);
    expect(t.getSemantics(find.text('Before you add friends')).flagsCollection.isHeader, isTrue);
    expect(find.text('You must be 13 or older to use friends.'), findsOneWidget);
    expect(find.text('I am 13 or older'), findsOneWidget);
    expect(t.widget<CheckboxListTile>(find.byType(CheckboxListTile)).value, isFalse);
    expect(_field, findsNothing);
    expect(_enabled(t, 'Continue'), isFalse);
    await _tap(t, _button('Continue'));
    expect(r.remote.calls, ['load $_a']);
    await _tap(t, find.byType(CheckboxListTile));
    expect(_enabled(t, 'Continue'), isTrue);
    await _tap(t, _button('Continue'));
    expect(r.remote.calls, contains('confirmAge $_a'));
    expect(find.text('Choose a username'), findsOneWidget);
    h.dispose();
    await r.close(t);
  });

  testWidgets('age: confirm keeps a username the account already has', (t) async {
    final r = await _Rig.open(t, setup: (x) => x.profiles[_a] = FakeProfileRemote.profile(name: 'alice'));
    await _tap(t, find.byType(CheckboxListTile));
    await _tap(t, _button('Continue'));
    expect(find.text('@alice'), findsOneWidget);
    expect(r.remote.calls, ['load $_a', 'confirmAge $_a', 'load $_a']);
    await r.close(t);
  });

  testWidgets('age: save fails: fixed text, stays; a second try works', (t) async {
    final r = await _Rig.open(t, setup: (x) => x.failConfirm = const SocketException('x'));
    await _tap(t, find.byType(CheckboxListTile));
    await _tap(t, _button('Continue'));
    expect(find.text('Not saved. Try again.'), findsOneWidget);
    expect(find.text('Before you add friends'), findsOneWidget);
    r.remote.failConfirm = null;
    await _tap(t, _button('Continue'));
    expect(find.text('Choose a username'), findsOneWidget);
    await r.close(t);
  });

  testWidgets('age: two taps while saving make one call', (t) async {
    final r = await _Rig.open(t, setup: (x) => x.confirmGate = Completer<void>());
    await _tap(t, find.byType(CheckboxListTile));
    await _tap(t, find.byType(AppButton));
    await _tap(t, find.byType(AppButton));
    expect(r.remote.calls.where((c) => c.startsWith('confirmAge')), hasLength(1));
    r.remote.confirmGate!.complete();
    await settle(t);
    await r.close(t);
  });

  testWidgets('username: texts, empty is off, save shows @name', (t) async {
    final h = t.ensureSemantics();
    final r = await _Rig.open(t, setup: _needName);
    for (final s in ['Choose a username', 'Friends use this name to find you.', '3 to 30 characters: a-z, 0-9 and _']) {
      expect(find.text(s), findsOneWidget, reason: s);
    }
    expect(find.byType(CheckboxListTile), findsNothing);
    expect(_enabled(t, 'Save username'), isFalse);
    await _type(t, 'anna_1');
    expect(_enabled(t, 'Save username'), isTrue);
    await _tap(t, _button('Save username'));
    expect(r.remote.calls, contains('setUsername $_a anna_1'));
    expect(find.text('Your username'), findsOneWidget);
    expect(find.text('@anna_1'), findsOneWidget);
    expect(find.bySemanticsLabel('Your username: anna_1'), findsOneWidget);
    h.dispose();
    await r.close(t);
  });

  testWidgets('username: lowercase, max 30, done key saves', (t) async {
    final r = await _Rig.open(t, setup: _needName);
    await _type(t, 'ANNA_B');
    expect(_text(t), 'anna_b');
    await _type(t, 'a' * 40);
    expect(_text(t), 'a' * 30);
    await _type(t, 'anna_b');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await settle(t);
    expect(find.text('@anna_b'), findsOneWidget);
    await r.close(t);
  });

  testWidgets('username: fixed error texts, cleared on edit', (t) async {
    final r = await _Rig.open(t, setup: (x) {
      _needName(x);
      x.taken.add('taken_one');
      x.blocked.add('blocked_one');
    });
    Future<void> fails(String name, String message, [Object? error]) async {
      r.remote.failSet = error;
      await _type(t, name);
      await _tap(t, _button('Save username'));
      expect(find.text(message), findsOneWidget, reason: name);
      expect(find.text('Choose a username'), findsOneWidget);
      await _type(t, '${name}x');
      expect(find.text(message), findsNothing, reason: 'cleared on edit: $name');
    }

    await fails('ab', 'Use 3 to 30 characters: a-z, 0-9 or _.');
    await fails('a-b-c', 'Use 3 to 30 characters: a-z, 0-9 or _.');
    await fails('taken_one', 'That username is taken. Try another one.');
    await fails('blocked_one', 'You cannot use that username. Choose another one.');
    await fails('offline_one', AuthErrorText.offline, const SocketException('x'));
    await fails('broken_one', AuthErrorText.unknown, StateError('server text'));
    await r.close(t);
  });

  testWidgets('username: two taps while saving make one call', (t) async {
    final r = await _Rig.open(t, setup: (x) {
      _needName(x);
      x.setGate = Completer<void>();
    });
    await _type(t, 'anna_1');
    await _tap(t, find.byType(AppButton));
    await _tap(t, find.byType(AppButton));
    expect(r.remote.calls.where((c) => c.startsWith('setUsername')), hasLength(1));
    r.remote.setGate!.complete();
    await settle(t);
    await r.close(t);
  });

  testWidgets('ready: own @username and the add field', (t) async {
    final r = await _Rig.open(t, setup: _named);
    expect(find.text('Your username'), findsOneWidget);
    expect(find.text('@alice'), findsOneWidget);
    expect(find.text('Your friend list comes soon.'), findsNothing);
    expect(_field, findsOneWidget);
    await r.close(t);
  });

  testWidgets('sign out then another account: no data of the previous user', (t) async {
    final r = await _Rig.open(t, setup: _named);
    await r.auth.signOut();
    await settle(t);
    expect(find.text('Add your friends'), findsOneWidget);
    expect(find.textContaining('alice'), findsNothing);
    await r.auth.signInGoogle();
    await settle(t);
    expect(find.textContaining('alice'), findsNothing);
    expect(find.text('Before you add friends'), findsOneWidget);
    expect(r.remote.calls, contains('load $_b'));
    await r.close(t);
  });

  testWidgets('direct account switch: old name gone while the new one loads', (t) async {
    final gate = Completer<void>();
    final r = await _Rig.open(t, setup: (x) {
      _named(x);
      x.loadGates[_b] = gate;
      x.profiles[_b] = FakeProfileRemote.profile(name: 'bob', age: true);
    });
    await r.auth.signInGoogle();
    await settle(t);
    expect(find.textContaining('alice'), findsNothing);
    expect(find.text('Loading friends…'), findsOneWidget);
    gate.complete();
    await settle(t);
    expect(find.text('@bob'), findsOneWidget);
    await r.close(t);
  });

  testWidgets('a late load of the previous user is dropped', (t) async {
    final gate = Completer<void>();
    final r = await _Rig.open(t, setup: (x) {
      _named(x);
      x.loadGates[_a] = gate;
      x.profiles[_b] = FakeProfileRemote.profile(name: 'bob', age: true);
    });
    await r.auth.signInGoogle();
    await settle(t);
    gate.complete();
    await settle(t);
    expect(find.text('@bob'), findsOneWidget);
    expect(find.textContaining('alice'), findsNothing);
    await r.close(t);
  });

  testWidgets('account switch clears the typed name and its error', (t) async {
    final r = await _Rig.open(t, setup: (x) {
      _needName(x);
      x.taken.add('alice_secret');
      x.profiles[_b] = FakeProfileRemote.profile(age: true);
    });
    await _type(t, 'alice_secret');
    await _tap(t, _button('Save username'));
    await r.auth.signInGoogle();
    await settle(t);
    expect(_text(t), isEmpty);
    expect(find.text('That username is taken. Try another one.'), findsNothing);
    await r.close(t);
  });

  testWidgets('account switch clears the age box', (t) async {
    final r = await _Rig.open(t);
    await _tap(t, find.byType(CheckboxListTile));
    await r.auth.signInGoogle();
    await settle(t);
    expect(t.widget<CheckboxListTile>(find.byType(CheckboxListTile)).value, isFalse);
    expect(_enabled(t, 'Continue'), isFalse);
    await r.close(t);
  });

  for (final (name, uid, setup) in <(String, String?, void Function(FakeProfileRemote)?)>[
    ('guest', null, null),
    ('load fail', _a, (x) => x.failLoad = const SocketException('x')),
    ('age', _a, null),
    ('username', _a, _needName),
    ('ready, 30 chars', _a, (x) => x.profiles[_a] = FakeProfileRemote.profile(name: 'w' * 30, age: true)),
  ]) {
    testWidgets('200% text at 360 dp, no overflow: $name', (t) async {
      final r = await _Rig.open(t, uid: uid, scale: 2, setup: setup);
      expect(find.byType(GlassCard), findsOneWidget);
      expect(t.takeException(), isNull);
      await r.close(t);
    });
  }

  testWidgets('pill: 5 tabs in order, Friends icon', (t) async {
    expect([for (final x in BottomPill.defaultTabs) x.$2], ['Map', 'Mountains', 'Stats', 'Friends', 'Settings']);
    expect(BottomPill.defaultTabs[3].$1.codePoint, 0xe4d6);
  });

  testWidgets('pill: 5 tabs fit 360 dp at large text', (t) async {
    final h = t.ensureSemantics();
    small(t);
    await t.pumpWidget(app(Scaffold(body: Center(child: BottomPill(index: 3, onChanged: (_) {}))), scale: 2));
    expect(t.takeException(), isNull);
    final pill = t.getRect(find.byType(BottomPill));
    expect(pill.left, greaterThanOrEqualTo(0));
    expect(pill.right, lessThanOrEqualTo(360));
    var right = pill.left;
    for (final l in ['Map', 'Mountains', 'Stats', 'Friends', 'Settings']) {
      final r = t.getRect(find.text(l)); // painted rect, after the scale-down
      expect(r.left, greaterThanOrEqualTo(right), reason: l);
      right = r.right;
    }
    expect(right, lessThanOrEqualTo(pill.right));
    expect(find.bySemanticsLabel('Friends, tab 4 of 5'), findsOneWidget);
    await expectTargets(t);
    h.dispose();
  });

  testWidgets('shell: Friends is the 4th tab, Settings the 5th', (t) async {
    small(t);
    await t.pumpWidget(app(const Shell(
      mapTab: SizedBox(),
      mountainsTab: SizedBox(),
      statsTab: SizedBox(),
      friendsTab: Text('friends body'),
      settingsTab: Text('settings body'),
    )));
    await t.tap(find.text('Friends'));
    await t.pumpAndSettle();
    expect(find.text('friends body'), findsOneWidget);
    expect(find.text('settings body'), findsNothing);
    await t.tap(find.text('Settings'));
    await t.pumpAndSettle();
    expect(find.text('settings body'), findsOneWidget);
    expect(find.text('friends body'), findsNothing);
  });
}
