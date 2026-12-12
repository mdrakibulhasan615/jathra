// T-048 friend profile and hide switches (written first). Texts from the ticket Design section. Fakes only.
import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/app/account/sync_controller.dart';
import 'package:summit_tracker/app/app_scope.dart';
import 'package:summit_tracker/app/bootstrap.dart';
import 'package:summit_tracker/app/friends/friend_profile_view.dart';
import 'package:summit_tracker/app/friends/friends_tab.dart';
import 'package:summit_tracker/app/settings/settings_service.dart';
import 'package:summit_tracker/data/data.dart';
import 'package:summit_tracker/design/design.dart';
import 'package:summit_tracker/social/friends_remote.dart';
import 'package:summit_tracker/sync/sync.dart';

import '../sync/sync_fakes.dart';
import 'friends_fakes.dart';
import 'helpers.dart';

const _a = 'uid-email';

const _full = FriendProfile(
  username: 'erin',
  countries: {
    'MYS': PlaceStatus.been,
    'FRA': PlaceStatus.been,
    'MLT': PlaceStatus.lived,
  },
  summits: ['peak:Q1', 'peak:Q2', 'peak:Q999'],
  wishlist: ['peak:Q3'],
);

class _Rig {
  _Rig(this.db, this.auth, this.profile, this.friends, this.c);
  final AppDb db;
  final FakeAuth auth;
  final FakeProfileRemote profile;
  final FakeFriendsRemote friends;
  final SyncController c;

  static Future<_Rig> open(
    WidgetTester t, {
    FriendProfile? erin = _full,
    double scale = 1,
    bool hideMap = false,
    bool hideSummits = false,
    void Function(FakeFriendsRemote f)? setup,
  }) async {
    t.view.physicalSize = const Size(360, 2400); // tall: every card is built and tappable
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final db = AppDb.memory();
    for (final (id, name, height) in [
      ('peak:Q1', 'Low Peak', 1200),
      ('peak:Q2', 'Kinabalu', 4095),
      ('peak:Q3', 'Fuji', 3776),
    ]) {
      await db.into(db.peaks).insert(PeaksCompanion.insert(id: id, name: name, height: height, lat: 0, lon: 0));
    }
    final repo = DriftPlacesRepository(db);
    final auth = FakeAuth()..currentUserId = _a;
    final profile = FakeProfileRemote(auth);
    profile.profiles[_a] =
        FakeProfileRemote.profile(name: 'alice', age: true, hideMap: hideMap, hideSummits: hideSummits);
    final friends = FakeFriendsRemote(auth)
      ..ownName = 'alice'
      ..lists[_a] = [
        FakeFriendsRemote.entry('erin', FriendState.friend),
        FakeFriendsRemote.entry('carol', FriendState.incoming),
        FakeFriendsRemote.entry('dave', FriendState.outgoing),
      ];
    if (erin != null) friends.friendProfiles['id-erin'] = erin;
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
    return _Rig(db, auth, profile, friends, c);
  }

  Future<void> close(WidgetTester t) async {
    c.dispose();
    await t.pumpWidget(const SizedBox());
    await closeDb(t, db);
  }
}

final _view = find.byType(FriendProfileView);
final _erin = find.byKey(const Key('friend-open-id-erin'));
Finder _button(String label) => find.widgetWithText(AppButton, label);
Finder _in(String text) => find.descendant(of: _view, matching: find.text(text));
Finder _toggle(String label) => find.byWidgetPredicate((w) => w is GlassToggle && w.label == label);
GlassToggle _switch(WidgetTester t, String label) => t.widget<GlassToggle>(_toggle(label));

Future<void> _wait(WidgetTester t) async {
  await settle(t);
  await t.pump(const Duration(milliseconds: 500)); // route and sheet transitions
  await settle(t);
}

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pump();
  await t.tap(f);
  await _wait(t);
}

void main() {
  setUpAll(loadAppFont);

  group('open', () {
    testWidgets('only friend rows open a profile; name area is 48 dp with a label', (t) async {
      final h = t.ensureSemantics();
      final r = await _Rig.open(t);
      expect(_erin, findsOneWidget);
      expect(t.getSize(_erin).height, greaterThanOrEqualTo(48));
      expect(find.bySemanticsLabel('View profile of @erin'), findsOneWidget);
      expect(find.byKey(const Key('friend-open-id-carol')), findsNothing);
      expect(find.byKey(const Key('friend-open-id-dave')), findsNothing);
      await _tap(t, _erin);
      expect(_view, findsOneWidget);
      expect(r.friends.calls, contains('profile $_a id-erin'));
      h.dispose();
      await r.close(t);
    });

    testWidgets('refetch on each open; Friends list reloads after back', (t) async {
      final r = await _Rig.open(t);
      await _tap(t, _erin);
      final lists = r.friends.count('list ');
      Navigator.of(t.element(_view)).pop();
      await _wait(t);
      expect(r.friends.count('list '), greaterThan(lists));
      await _tap(t, _erin);
      expect(r.friends.count('profile '), 2);
      await r.close(t);
    });
  });

  group('content', () {
    testWidgets('countries grouped with counts; summits by height; unknown peak counted; wishlist', (t) async {
      final h = t.ensureSemantics();
      final r = await _Rig.open(t);
      await _tap(t, _erin);
      expect(find.bySemanticsLabel('Been, 2 countries'), findsOneWidget);
      expect(find.bySemanticsLabel('Lived, 1 country'), findsOneWidget);
      expect(_in('France, Malaysia'), findsOneWidget);
      expect(_in('Malta'), findsOneWidget);
      expect(_in('None yet.'), findsOneWidget); // Wishlist group
      expect(find.bySemanticsLabel('Kinabalu, 4,095 metres'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('^Summits: 3')), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('^Highest: 4,?095.*Kinabalu')), findsOneWidget);
      expect(
        t.getTopLeft(find.bySemanticsLabel('Kinabalu, 4,095 metres')).dy,
        lessThan(t.getTopLeft(find.bySemanticsLabel('Low Peak, 1,200 metres')).dy),
      );
      expect(_in('1 peak is not in this version of Jathra.'), findsOneWidget);
      expect(find.textContaining('peak:Q'), findsNothing);
      expect(_in('Peak wishlist (1)'), findsOneWidget);
      expect(find.bySemanticsLabel('Fuji, 3,776 metres'), findsOneWidget);
      h.dispose();
      await r.close(t);
    });

    testWidgets('empty lists: empty texts, not hidden texts', (t) async {
      final r = await _Rig.open(t,
          erin: const FriendProfile(username: 'erin', countries: {}, summits: [], wishlist: []));
      await _tap(t, _erin);
      expect(_in('@erin has not marked any countries yet.'), findsOneWidget);
      expect(_in('@erin has not logged any summits yet.'), findsOneWidget);
      expect(_in('No peaks on the wishlist yet.'), findsOneWidget);
      expect(find.textContaining('hides'), findsNothing);
      await r.close(t);
    });

    testWidgets('hidden: hidden texts, no wishlist card', (t) async {
      final r = await _Rig.open(t, erin: const FriendProfile(username: 'erin'));
      await _tap(t, _erin);
      expect(_in('@erin hides their map.'), findsOneWidget);
      expect(_in('@erin hides their summits and peak wishlist.'), findsOneWidget);
      expect(find.textContaining('Peak wishlist ('), findsNothing);
      expect(find.textContaining('yet.'), findsNothing);
      await r.close(t);
    });

    testWidgets('null username uses the fallback', (t) async {
      final r = await _Rig.open(t, erin: const FriendProfile());
      await _tap(t, _erin);
      expect(_in('This friend hides their map.'), findsOneWidget);
      await r.close(t);
    });

    testWidgets('large text: no overflow', (t) async {
      final r = await _Rig.open(t, scale: 2);
      await _tap(t, _erin);
      expect(t.takeException(), isNull);
      await r.close(t);
    });
  });

  group('states', () {
    testWidgets('loading text while the call waits', (t) async {
      final gate = Completer<void>();
      final r = await _Rig.open(t, setup: (f) => f.profileGate = gate);
      await _tap(t, _erin);
      expect(_in('Loading profile…'), findsOneWidget);
      gate.complete();
      await _wait(t);
      expect(_in('Loading profile…'), findsNothing);
      await r.close(t);
    });

    testWidgets('not found: text and back button', (t) async {
      final r = await _Rig.open(t, erin: null);
      await _tap(t, _erin);
      expect(_in('Profile not available'), findsOneWidget);
      expect(_in('You cannot see this profile.'), findsOneWidget);
      expect(_button('Try again'), findsNothing);
      await _tap(t, _button('Back to friends'));
      expect(_view, findsNothing);
      await r.close(t);
    });

    testWidgets('network error: retry loads the profile', (t) async {
      final r = await _Rig.open(t, setup: (f) => f.failProfile = const SocketException('x'));
      await _tap(t, _erin);
      expect(_in('Profile did not load'), findsOneWidget);
      expect(_in('Check the internet and try again.'), findsOneWidget);
      r.friends.failProfile = null;
      await _tap(t, _button('Try again'));
      expect(_in('Countries'), findsOneWidget);
      await r.close(t);
    });

    testWidgets('account switch closes the screen and drops the late result', (t) async {
      final gate = Completer<void>();
      final r = await _Rig.open(t, setup: (f) => f.profileGate = gate);
      await _tap(t, _erin);
      await r.auth.signInGoogle();
      await _wait(t);
      gate.complete();
      await _wait(t);
      expect(_view, findsNothing);
      expect(find.text('France, Malaysia'), findsNothing);
      expect(t.takeException(), isNull);
      await r.close(t);
    });
  });

  group('hide switches', () {
    testWidgets('show the saved values and texts', (t) async {
      final r = await _Rig.open(t, hideSummits: true);
      for (final s in [
        'What friends see',
        'Hide my map',
        'Friends do not see your countries.',
        'Hide my summits',
        'Friends do not see your summits or peak wishlist.',
      ]) {
        expect(find.text(s), findsOneWidget, reason: s);
      }
      expect(_switch(t, 'Hide my map').value, isFalse);
      expect(_switch(t, 'Hide my summits').value, isTrue);
      await r.close(t);
    });

    testWidgets('optimistic; taps ignored while saving; each switch keeps the other', (t) async {
      final r = await _Rig.open(t);
      final gate = Completer<void>();
      r.profile.hidesGate = gate;
      await _tap(t, find.text('Hide my map'));
      expect(_switch(t, 'Hide my map').value, isTrue);
      expect(_switch(t, 'Hide my map').onChanged, isNotNull);
      await _tap(t, find.text('Hide my map'));
      expect(r.profile.calls.where((c) => c.startsWith('setHides')), ['setHides $_a true false']);
      gate.complete();
      await _wait(t);
      await _tap(t, find.text('Hide my summits'));
      expect(r.profile.calls.last, 'setHides $_a true true');
      expect(_switch(t, 'Hide my map').value, isTrue);
      expect(_switch(t, 'Hide my summits').value, isTrue);
      await r.close(t);
    });

    testWidgets('save error: revert and error line', (t) async {
      final r = await _Rig.open(t);
      r.profile.failHides = const SocketException('x');
      await _tap(t, find.text('Hide my map'));
      expect(_switch(t, 'Hide my map').value, isFalse);
      expect(find.textContaining('Not saved. '), findsOneWidget);
      await r.close(t);
    });
  });
}
