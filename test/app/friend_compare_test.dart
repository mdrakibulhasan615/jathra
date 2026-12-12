// T-049 compare with a friend (written first). View tests use FakeProbe; wiring tests enter through FriendsTab
// and read what FriendCompareView was given, so no wrapper API is fixed here.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/app/account/sync_controller.dart';
import 'package:summit_tracker/app/app_scope.dart';
import 'package:summit_tracker/app/bootstrap.dart';
import 'package:summit_tracker/app/friends/friend_compare_view.dart';
import 'package:summit_tracker/app/friends/friends_tab.dart';
import 'package:summit_tracker/app/map/status_colors.dart';
import 'package:summit_tracker/app/settings/settings_service.dart';
import 'package:summit_tracker/data/data.dart';
import 'package:summit_tracker/design/design.dart';
import 'package:summit_tracker/social/friends_remote.dart';
import 'package:summit_tracker/sync/sync.dart';

import '../sync/sync_fakes.dart';
import 'fakes.dart';
import 'friends_fakes.dart';
import 'helpers.dart';

const _a = 'uid-email';

const _them = FriendProfile(
  username: 'erin',
  countries: {
    'MYS': PlaceStatus.been,
    'FRA': PlaceStatus.been,
    'MLT': PlaceStatus.lived,
    'SOM': PlaceStatus.wishlist,
  },
  summits: ['peak:Q1', 'peak:Q2', 'peak:Q999'],
  wishlist: ['peak:Q3', 'peak:Q1'],
);

const _myCountries = {
  'MYS': PlaceStatus.lived,
  'FRA': PlaceStatus.wishlist,
  'MLI': PlaceStatus.been,
  'SOM': PlaceStatus.been,
  'MWI': PlaceStatus.wishlist,
};

const _bothStatuses = {
  'MYS': Status.been, // shared
  'MLI': Status.lived, // only you
  'SOM': Status.lived,
  'FRA': Status.wishlist, // only them
  'MLT': Status.wishlist,
};

const _peakRows = [
  ('peak:Q1', 'Low Peak', 1200),
  ('peak:Q2', 'Kinabalu', 4095),
  ('peak:Q3', 'Fuji', 3776),
  ('peak:Q4', 'Rinjani', 3726),
];

// ---- view ----

Future<FakeProbe> _pumpView(WidgetTester t, {FriendProfile them = _them, double scale = 1}) async {
  t.view.physicalSize = const Size(360, 2400);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final probe = FakeProbe();
  await t.pumpWidget(app(
    FriendCompareView(
      name: '@erin',
      them: them,
      mine: const CompareMine(
        countries: _myCountries,
        summits: ['peak:Q4', 'peak:Q1'],
        wishlist: ['peak:Q3', 'peak:Q2'],
      ),
      peaks: {
        for (final (id, name, h) in _peakRows) id: Peak(id: id, name: name, height: h, lat: 0, lon: 0),
      },
      countryNames: testNames,
      mapFactory: () => probe,
    ),
    scale: scale,
  ));
  await t.pumpAndSettle();
  return probe;
}

Finder _chip(String word) => find.widgetWithText(PillChip, word);

Future<void> _mode(WidgetTester t, String word) async {
  await t.tap(_chip(word));
  await t.pumpAndSettle();
}

// ---- wiring ----

/// Delegates to Drift. [failing]/[gate] act on the two reads the compare screen may use.
class _Repo implements PlacesRepository {
  _Repo(this.inner);
  final DriftPlacesRepository inner;
  bool failing = false;
  Completer<void>? gate;

  @override
  Future<List<Place>> list() async {
    await gate?.future;
    if (failing) throw StateError('db');
    return inner.list();
  }

  @override
  Stream<Map<String, PlaceStatus>> watchStatuses() async* {
    await gate?.future;
    if (failing) throw StateError('db');
    yield* inner.watchStatuses();
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Rig {
  _Rig(this.db, this.auth, this.repo, this.c);
  final AppDb db;
  final FakeAuth auth;
  final _Repo repo;
  final SyncController c;

  /// Seeds my data, opens FriendsTab, opens erin's profile.
  static Future<_Rig> open(WidgetTester t, {FriendProfile them = _them}) async {
    t.view.physicalSize = const Size(360, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final db = AppDb.memory();
    for (final (id, name, h) in _peakRows) {
      await db.into(db.peaks).insert(PeaksCompanion.insert(id: id, name: name, height: h, lat: 0, lon: 0));
    }
    final drift = DriftPlacesRepository(db);
    for (final e in _myCountries.entries) {
      await drift.setStatus(e.key, e.value);
    }
    final peaks = DriftPeaksRepository(db);
    await peaks.addClimb('peak:Q4', year: 2020);
    await peaks.addClimb('peak:Q4', year: 2021); // same peak: one summit
    await peaks.addClimb('peak:Q1', year: 2021);
    final gone = await peaks.addClimb('peak:Q2', year: 2022);
    await peaks.deleteClimb(gone.id); // deleted: not a summit
    await peaks.addToWishlist('peak:Q3');
    await peaks.addToWishlist('peak:Q2');

    final auth = FakeAuth()..currentUserId = _a;
    final profile = FakeProfileRemote(auth);
    profile.profiles[_a] = FakeProfileRemote.profile(name: 'alice', age: true);
    final friends = FakeFriendsRemote(auth)
      ..ownName = 'alice'
      ..lists[_a] = [FakeFriendsRemote.entry('erin', FriendState.friend)]
      ..friendProfiles['id-erin'] = them;
    final c = SyncController(auth: auth, sync: SyncService(drift, FakeRemote(), db), repo: drift)..start();
    final repo = _Repo(drift);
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
          data: MediaQuery.of(ctx).copyWith(disableAnimations: true),
          child: AppScope(services: s, child: w!),
        ),
        home: const FriendsTab(),
      ),
    );
    await settle(t);
    await _tap(t, find.byKey(const Key('friend-open-id-erin')));
    return _Rig(db, auth, repo, c);
  }

  Future<void> close(WidgetTester t) async {
    c.dispose();
    await t.pumpWidget(const SizedBox());
    await closeDb(t, db);
  }
}

Finder _button(String label) => find.widgetWithText(AppButton, label);
final _compare = find.byType(FriendCompareView);
FriendCompareView _widget(WidgetTester t) => t.widget<FriendCompareView>(_compare);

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

void main() {
  setUpAll(loadAppFont);

  group('view', () {
    testWidgets('shared / only you / only them: counts and names; wishlist not counted', (t) async {
      final h = t.ensureSemantics();
      await _pumpView(t);
      expect(find.bySemanticsLabel('Shared, 1 country'), findsOneWidget);
      expect(find.bySemanticsLabel('Only you, 2 countries'), findsOneWidget);
      expect(find.bySemanticsLabel('Only them, 2 countries'), findsOneWidget);
      expect(find.text('Malaysia'), findsOneWidget);
      expect(find.text('Mali, Somalia'), findsOneWidget);
      expect(find.text('France, Malta'), findsOneWidget);
      expect(find.textContaining('Malawi'), findsNothing);
      h.dispose();
    });

    testWidgets('probe statuses per mode; legend words per mode', (t) async {
      final probe = await _pumpView(t);
      expect(probe.marks, _bothStatuses);
      expect(find.text('Shared'), findsNWidgets(2)); // legend + list
      await _mode(t, 'You');
      expect(probe.marks, {for (final e in _myCountries.entries) e.key: Status.fromPlace(e.value)});
      expect(find.text('Been'), findsOneWidget);
      expect(find.text('Wishlist'), findsOneWidget);
      expect(find.text('Shared'), findsOneWidget);
      await _mode(t, 'Them');
      expect(probe.marks, {for (final e in _them.countries!.entries) e.key: Status.fromPlace(e.value)});
      await _mode(t, 'Both');
      expect(probe.marks, _bothStatuses);
      await t.pumpWidget(const SizedBox());
      expect(probe.disposed, isTrue);
    });

    testWidgets('summit counts, highest, shared wishlist', (t) async {
      final h = t.ensureSemantics();
      await _pumpView(t);
      expect(find.bySemanticsLabel(RegExp('^You: 2 ?summits')), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('^Them: 3 ?summits')), findsOneWidget);
      expect(find.text('Highest: Rinjani, 3,726 m'), findsOneWidget);
      expect(find.text('Highest: Kinabalu, 4,095 m'), findsOneWidget);
      expect(find.text('Shared peak wishlist (1)'), findsOneWidget);
      expect(find.bySemanticsLabel('Fuji, 3,776 metres'), findsOneWidget);
      h.dispose();
    });

    testWidgets('hidden map: note, You only, Them/Both disabled', (t) async {
      final probe = await _pumpView(t,
          them: const FriendProfile(username: 'erin', summits: ['peak:Q1'], wishlist: []));
      expect(find.text('@erin hides their map. Only your map shows.'), findsOneWidget);
      expect(t.widget<PillChip>(_chip('Them')).onTap, isNull);
      expect(t.widget<PillChip>(_chip('Both')).onTap, isNull);
      expect(probe.marks, {for (final e in _myCountries.entries) e.key: Status.fromPlace(e.value)});
      expect(find.textContaining('Only them'), findsNothing);
      expect(find.text('No peak is on both wishlists yet.'), findsOneWidget);
    });

    testWidgets('hidden summits: note, your count only, no wishlist card', (t) async {
      final h = t.ensureSemantics();
      await _pumpView(t, them: const FriendProfile(username: 'erin', countries: {}));
      expect(find.text('@erin hides their summits and peak wishlist.'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('^You: 2 ?summits')), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('^Them:')), findsNothing);
      expect(find.textContaining('Shared peak wishlist'), findsNothing);
      h.dispose();
    });

    testWidgets('large text: no overflow', (t) async {
      await _pumpView(t, scale: 2);
      expect(t.takeException(), isNull);
    });
  });

  group('wiring', () {
    testWidgets('Compare button opens the screen with my data and the friend profile', (t) async {
      final h = t.ensureSemantics();
      final r = await _Rig.open(t);
      expect(_button('Compare'), findsOneWidget);
      await _tap(t, _button('Compare'));
      expect(_compare, findsOneWidget);
      final w = _widget(t);
      expect(w.name, '@erin');
      expect(w.them, same(_them));
      expect(w.failed, isFalse);
      expect(w.mine!.countries, _myCountries);
      expect(w.mine!.summits, unorderedEquals(['peak:Q4', 'peak:Q1']));
      expect(w.mine!.wishlist, unorderedEquals(['peak:Q3', 'peak:Q2']));
      expect(w.peaks.keys, unorderedEquals(['peak:Q1', 'peak:Q2', 'peak:Q3', 'peak:Q4']));
      expect(w.countryNames['MYS'], 'Malaysia');
      expect(find.bySemanticsLabel('Only you, 2 countries'), findsOneWidget);
      expect(find.text('Highest: Rinjani, 3,726 m'), findsOneWidget);
      expect(find.text('Shared peak wishlist (1)'), findsOneWidget);
      h.dispose();
      await r.close(t);
    });

    testWidgets('loading until my data arrives', (t) async {
      final r = await _Rig.open(t);
      final gate = Completer<void>();
      r.repo.gate = gate;
      await _tap(t, _button('Compare'));
      expect(find.text('Loading comparison…'), findsOneWidget);
      gate.complete();
      await _wait(t);
      expect(find.text('Loading comparison…'), findsNothing);
      expect(_widget(t).mine, isNotNull);
      await r.close(t);
    });

    testWidgets('load failure: failed state, retry loads', (t) async {
      final r = await _Rig.open(t);
      r.repo.failing = true;
      await _tap(t, _button('Compare'));
      expect(find.text('Your data did not load'), findsOneWidget);
      r.repo.failing = false;
      await _tap(t, _button('Try again'));
      expect(find.text('Your data did not load'), findsNothing);
      expect(_widget(t).mine!.countries, _myCountries);
      await r.close(t);
    });

    testWidgets('account switch removes the compare screen and drops the late result', (t) async {
      final r = await _Rig.open(t);
      final gate = Completer<void>();
      r.repo.gate = gate;
      await _tap(t, _button('Compare'));
      expect(_compare, findsOneWidget);
      await r.auth.signInGoogle();
      await _wait(t);
      gate.complete();
      await _wait(t);
      expect(_compare, findsNothing);
      expect(find.text('Highest: Kinabalu, 4,095 m'), findsNothing);
      expect(t.takeException(), isNull);
      await r.close(t);
    });
  });
}
