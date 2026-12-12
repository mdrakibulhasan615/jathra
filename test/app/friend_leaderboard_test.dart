// T-052 friends leaderboard (written first). Texts from the ticket Design section. Fakes only.
import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/app/account/sync_controller.dart';
import 'package:summit_tracker/app/app_scope.dart';
import 'package:summit_tracker/app/bootstrap.dart';
import 'package:summit_tracker/app/friends/friend_leaderboard_view.dart';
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
const _none = 'No friends to compare yet. Add a friend by username.';

const _me = LeaderEntry(_a, 'alice', countries: 20, summits: 1);

// Countries: alice 20, bob 14, cara 14, dan 0. Summits: bob 5, then alice, cara, dan tie at 1.
const _rows = [
  LeaderEntry('id-dan', 'dan', countries: 0, summits: 1),
  LeaderEntry('id-cara', 'cara', countries: 14, summits: 1),
  _me,
  LeaderEntry('id-bob', 'bob', countries: 14, summits: 5),
];

class _Rig {
  _Rig(this.db, this.auth, this.friends, this.c);
  final AppDb db;
  final FakeAuth auth;
  final FakeFriendsRemote friends;
  final SyncController c;

  /// Pumps the Friends tab. [open] taps the Leaderboard button.
  static Future<_Rig> start(
    WidgetTester t, {
    List<LeaderEntry> rows = _rows,
    double scale = 1,
    bool open = true,
    void Function(FakeFriendsRemote f)? setup,
  }) async {
    t.view.physicalSize = const Size(360, 2400); // tall: every row is built and tappable
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final db = AppDb.memory();
    final repo = DriftPlacesRepository(db);
    final auth = FakeAuth()..currentUserId = _a;
    final profile = FakeProfileRemote(auth);
    profile.profiles[_a] = FakeProfileRemote.profile(name: 'alice', age: true);
    final friends = FakeFriendsRemote(auth)
      ..ownName = 'alice'
      ..leaderboards[_a] = rows;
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
    final r = _Rig(db, auth, friends, c);
    if (open) await _tap(t, _button('Leaderboard'));
    return r;
  }

  Future<void> close(WidgetTester t) async {
    c.dispose();
    await t.pumpWidget(const SizedBox());
    await closeDb(t, db);
  }
}

final _view = find.byType(FriendLeaderboardView);
Finder _button(String label) => find.widgetWithText(AppButton, label);
Finder _chip(String label) => find.descendant(of: _view, matching: find.widgetWithText(PillChip, label));
Finder _in(String text) => find.descendant(of: _view, matching: find.text(text));
Finder _row(Pattern label) => find.bySemanticsLabel(label);
final _anyRow = find.bySemanticsLabel(RegExp('^Rank '));

Future<void> _wait(WidgetTester t) async {
  await settle(t);
  await t.pump(const Duration(milliseconds: 500)); // route transitions
  await settle(t);
}

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pump();
  await t.tap(f);
  await _wait(t);
}

/// The rows exist and sit top to bottom in this order.
void _order(WidgetTester t, List<Pattern> labels) {
  expect(_anyRow, findsNWidgets(labels.length));
  var last = double.negativeInfinity;
  for (final l in labels) {
    expect(_row(l), findsOneWidget, reason: '$l');
    final y = t.getTopLeft(_row(l)).dy;
    expect(y, greaterThan(last), reason: '$l');
    last = y;
  }
}

void main() {
  setUpAll(loadAppFont);

  group('entry', () {
    testWidgets('button opens the screen; back returns', (t) async {
      final r = await _Rig.start(t, open: false);
      expect(_view, findsNothing);
      expect(r.friends.count('leaderboard '), 0);
      await _tap(t, _button('Leaderboard'));
      expect(_view, findsOneWidget);
      expect(r.friends.count('leaderboard '), 1);
      expect(_in('Leaderboard'), findsOneWidget);
      Navigator.of(t.element(_view)).pop();
      await _wait(t);
      expect(_view, findsNothing);
      await _tap(t, _button('Leaderboard'));
      expect(r.friends.count('leaderboard '), 2, reason: 'fetched on each open');
      await r.close(t);
    });
  });

  group('ranking', () {
    testWidgets('countries is the default: value desc, then name; 1,2,2,4; 0 is a value', (t) async {
      final h = t.ensureSemantics();
      final r = await _Rig.start(t);
      expect(_in('Countries visited'), findsOneWidget);
      _order(t, [
        'Rank 1, you, @alice, 20 countries',
        'Rank 2, tied, @bob, 14 countries',
        'Rank 2, tied, @cara, 14 countries',
        'Rank 4, @dan, 0 countries',
      ]);
      h.dispose();
      await r.close(t);
    });

    testWidgets('summits chip ranks by summits; singular word; tied own row', (t) async {
      final h = t.ensureSemantics();
      final r = await _Rig.start(t);
      await _tap(t, _chip('Summits'));
      expect(_in('Summits climbed'), findsOneWidget);
      expect(_in('Countries visited'), findsNothing);
      _order(t, [
        'Rank 1, @bob, 5 summits',
        RegExp(r'^Rank 2, (tied, you|you, tied), @alice, 1 summit$'),
        'Rank 2, tied, @cara, 1 summit',
        'Rank 2, tied, @dan, 1 summit',
      ]);
      await _tap(t, _chip('Countries'));
      expect(_in('Countries visited'), findsOneWidget);
      expect(r.friends.count('leaderboard '), 1, reason: 'the switch does not fetch');
      h.dispose();
      await r.close(t);
    });

    testWidgets('own row is marked (You); others are not', (t) async {
      final r = await _Rig.start(t);
      expect(_in('@alice (You)'), findsOneWidget);
      expect(_in('@bob'), findsOneWidget);
      expect(find.textContaining('(You)'), findsOneWidget);
      expect(find.textContaining('hide'), findsNothing);
      expect(find.text(_none), findsNothing);
      await r.close(t);
    });

    testWidgets('hidden value: left out of that ranking only, one friend note', (t) async {
      final h = t.ensureSemantics();
      final r = await _Rig.start(t, rows: const [
        _me,
        LeaderEntry('id-bob', 'bob', summits: 5),
        LeaderEntry('id-cara', 'cara', countries: 14),
        LeaderEntry('id-dan', 'dan', countries: 3, summits: 0),
      ]);
      _order(t, [
        'Rank 1, you, @alice, 20 countries',
        'Rank 2, @cara, 14 countries',
        'Rank 3, @dan, 3 countries',
      ]);
      expect(_in('@bob'), findsNothing);
      expect(_in('1 friend hides their map.'), findsOneWidget);
      await _tap(t, _chip('Summits'));
      _order(t, [
        'Rank 1, @bob, 5 summits',
        'Rank 2, you, @alice, 1 summit',
        'Rank 3, @dan, 0 summits',
      ]);
      expect(_in('@cara'), findsNothing);
      expect(_in('1 friend hides their summits.'), findsOneWidget);
      expect(find.textContaining('their map'), findsNothing);
      h.dispose();
      await r.close(t);
    });

    testWidgets('all friends hidden: plural note, not the no-friends text', (t) async {
      final r = await _Rig.start(t, rows: const [
        _me,
        LeaderEntry('id-bob', 'bob'),
        LeaderEntry('id-cara', 'cara'),
      ]);
      expect(_in('2 friends hide their map.'), findsOneWidget);
      expect(find.text(_none), findsNothing);
      await _tap(t, _chip('Summits'));
      expect(_in('2 friends hide their summits.'), findsOneWidget);
      await r.close(t);
    });

    testWidgets('only self: own row and the add text', (t) async {
      final h = t.ensureSemantics();
      final r = await _Rig.start(t, rows: const [_me]);
      _order(t, ['Rank 1, you, @alice, 20 countries']);
      expect(_in(_none), findsOneWidget);
      expect(find.textContaining('their map'), findsNothing);
      h.dispose();
      await r.close(t);
    });
  });

  group('states', () {
    testWidgets('zero rows: suspended text, no chips', (t) async {
      final r = await _Rig.start(t, rows: const []);
      expect(_in('Your account is suspended. Contact $supportEmail.'), findsOneWidget);
      expect(find.descendant(of: _view, matching: find.byType(PillChip)), findsNothing);
      expect(find.text(_none), findsNothing);
      await r.close(t);
    });

    testWidgets('loading text while the call waits, no chips', (t) async {
      final gate = Completer<void>();
      final r = await _Rig.start(t, setup: (f) => f.leaderboardGates[_a] = gate);
      expect(_in('Loading leaderboard…'), findsOneWidget);
      expect(find.descendant(of: _view, matching: find.byType(PillChip)), findsNothing);
      gate.complete();
      await _wait(t);
      expect(_in('Loading leaderboard…'), findsNothing);
      expect(_in('@bob'), findsOneWidget);
      await r.close(t);
    });

    testWidgets('error: no chips; retry loads the list', (t) async {
      final r = await _Rig.start(t, setup: (f) => f.failLeaderboard = const SocketException('x'));
      expect(_in('Leaderboard did not load'), findsOneWidget);
      expect(_in('Check the internet and try again.'), findsOneWidget);
      expect(find.descendant(of: _view, matching: find.byType(PillChip)), findsNothing);
      r.friends.failLeaderboard = null;
      await _tap(t, _button('Try again'));
      expect(_in('Leaderboard did not load'), findsNothing);
      expect(_in('@bob'), findsOneWidget);
      expect(r.friends.count('leaderboard '), 2);
      await r.close(t);
    });

    testWidgets('account switch closes the loaded screen', (t) async {
      final r = await _Rig.start(t);
      await r.auth.signInGoogle();
      await _wait(t);
      expect(_view, findsNothing);
      expect(find.text('@bob'), findsNothing);
      expect(t.takeException(), isNull);
      await r.close(t);
    });

    testWidgets('account switch during load drops the late result', (t) async {
      final gate = Completer<void>();
      final r = await _Rig.start(t, setup: (f) => f.leaderboardGates[_a] = gate);
      await r.auth.signInGoogle();
      await _wait(t);
      gate.complete();
      await _wait(t);
      expect(_view, findsNothing);
      expect(find.text('@bob'), findsNothing);
      expect(t.takeException(), isNull);
      await r.close(t);
    });
  });

  group('large text', () {
    const long = 'abcdefghij_abcdefghij_abcdefgh'; // 30 characters, the maximum
    const rows = [_me, LeaderEntry('id-long', long, countries: 14, summits: 190)];

    testWidgets('scale 1: count is a number only', (t) async {
      final r = await _Rig.start(t, rows: rows);
      expect(_in('14'), findsOneWidget);
      expect(_in('14 countries'), findsNothing);
      await r.close(t);
    });

    testWidgets('scale 2 at 360 dp: no overflow, count with unit below the name, no ellipsis', (t) async {
      final r = await _Rig.start(t, rows: rows, scale: 2);
      expect(t.takeException(), isNull);
      expect(_in('14 countries'), findsOneWidget);
      expect(
        t.getTopLeft(_in('14 countries')).dy,
        greaterThanOrEqualTo(t.getBottomLeft(_in('@$long')).dy),
      );
      expect(t.widget<Text>(_in('@$long')).overflow, isNot(TextOverflow.ellipsis));
      await _tap(t, _chip('Summits'));
      expect(t.takeException(), isNull);
      expect(_in('190 summits'), findsOneWidget);
      await r.close(t);
    });
  });
}
