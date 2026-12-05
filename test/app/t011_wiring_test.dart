// T-011 wiring: Settings sign-in sheet and error texts, sign-out warning, owner mismatch, sync timing,
// and guest-only when the Supabase config is missing. Fakes only: no network, no real account.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/app/account/account_views.dart';
import 'package:summit_tracker/app/account/sync_controller.dart';
import 'package:summit_tracker/app/bootstrap.dart';
import 'package:summit_tracker/app/settings/settings_service.dart';
import 'package:summit_tracker/app/settings/settings_tab.dart';
import 'package:summit_tracker/data/data.dart';
import 'package:summit_tracker/sync/sync.dart';

import '../sync/sync_fakes.dart';
import 'helpers.dart';

const _email = 'person@example.invalid'; // made up

/// [FakeAuth] that throws [fail] on email sign-in while it is set.
class _Auth extends FakeAuth {
  Object? fail;
  @override
  Future<String> signInEmail(String email, String password) async {
    final f = fail;
    if (f != null) throw f;
    return super.signInEmail(email, password);
  }
}

/// Real stores turn a network failure into [SyncOffline]; the fake throws [FakeOffline].
class _Remote extends FakeRemote {
  @override
  Future<void> upsertPlaces(List<RemotePlace> incoming) async {
    if (offline) throw const SyncOffline();
    return super.upsertPlaces(incoming);
  }
}

class _Rig {
  _Rig(this.db, this.repo, this.remote, this.auth, this.c);
  final AppDb db;
  final DriftPlacesRepository repo;
  final FakeRemote remote;
  final _Auth auth;
  final SyncController c;

  static Future<_Rig> open(WidgetTester t, {String? signedIn, Future<void> Function(_Rig r)? before}) async {
    t.view.physicalSize = const Size(800, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final db = AppDb.memory();
    final repo = DriftPlacesRepository(db);
    final remote = _Remote();
    final auth = _Auth()..currentUserId = signedIn;
    final c = SyncController(auth: auth, sync: SyncService(repo, remote, db), repo: repo, email: () => _email);
    final r = _Rig(db, repo, remote, auth, c);
    if (before != null) await t.runAsync(() => before(r));
    c.start();
    final s = AppServices(
      db: db,
      repo: repo,
      guest: GuestService(db),
      settings: SettingsService(db),
      countryNames: testNames,
      account: c,
    );
    await t.pumpWidget(host(s, const SettingsTab()));
    await settle(t);
    return r;
  }

  Future<void> close(WidgetTester t) async {
    c.dispose();
    await t.pumpWidget(const SizedBox());
    await closeDb(t, db);
  }
}

Future<void> _type(WidgetTester t, String key, String text) => t.enterText(
      find.descendant(of: find.byKey(Key(key)), matching: find.byType(EditableText)),
      text,
    );

void main() {
  testWidgets('settings: sign-in opens the sheet, errors map to fixed texts, success closes it', (t) async {
    final r = await _Rig.open(t);
    expect(find.byKey(const Key('account-email')), findsNothing);
    await t.tap(find.byKey(const Key('account-sign-in')));
    await t.pumpAndSettle();
    expect(find.byType(SignInView), findsOneWidget);

    await _type(t, 'sign-in-email', _email);
    await _type(t, 'sign-in-password', 'password-123');
    r.auth.fail = const AuthFailure(AuthErrorKind.invalidCredentials);
    await t.tap(find.byKey(const Key('sign-in-submit')));
    await settle(t);
    expect(find.text(AuthErrorText.wrongCredentials), findsOneWidget);

    r.auth.fail = const SocketException('no route');
    await t.tap(find.byKey(const Key('sign-in-submit')));
    await settle(t);
    expect(find.text(AuthErrorText.offline), findsOneWidget);
    expect(find.text('no route'), findsNothing, reason: 'never a raw error text');

    r.auth.fail = null;
    await t.tap(find.byKey(const Key('sign-in-submit')));
    await t.pumpAndSettle();
    await settle(t);
    expect(find.byType(SignInView), findsNothing);
    expect(r.auth.currentUserId, 'uid-email');
    expect(find.text(_email), findsOneWidget);
    expect(find.text(SyncStatus.synced.text), findsOneWidget);
    await t.runAsync(() async => expect(await r.db.select(r.db.meta).get(), isNotEmpty));
    await r.close(t);
  });

  testWidgets('sign-out: the warning shows the unsynced count, then the rows leave the phone', (t) async {
    final r = await _Rig.open(t, signedIn: 'uid-a', before: (r) async {
      r.remote.offline = true; // the first sync fails: both rows stay dirty
      await r.db.into(r.db.meta).insert(MetaCompanion.insert(key: SyncService.ownerKey, value: 'uid-a'));
      await r.repo.setStatus('MYS', PlaceStatus.been);
      await r.repo.setStatus('FRA', PlaceStatus.lived);
    });
    expect(find.text(SyncStatus.offline.text), findsOneWidget);
    await t.tap(find.byKey(const Key('account-sign-out')));
    await t.pumpAndSettle();
    expect(find.textContaining('You have 2 changes not synced'), findsOneWidget);
    await t.tap(find.byKey(const Key('sign-out-confirm')));
    await t.pumpAndSettle();
    await settle(t);
    expect(r.auth.currentUserId, isNull);
    expect(find.byKey(const Key('account-sign-in')), findsOneWidget);
    await t.runAsync(() async {
      expect(await r.db.select(r.db.places).get(), isEmpty);
      expect(await (r.db.select(r.db.meta)..where((m) => m.key.equals(SyncService.ownerKey))).get(), isEmpty);
    });
    await r.close(t);
  });

  testWidgets('owner mismatch: the user is told; OK signs the new account out and keeps the rows', (t) async {
    final r = await _Rig.open(t, before: (r) async {
      await r.repo.setStatus('MYS', PlaceStatus.been);
      await r.db.into(r.db.meta).insert(MetaCompanion.insert(key: SyncService.ownerKey, value: 'uid-other'));
    });
    await t.tap(find.byKey(const Key('account-sign-in')));
    await t.pumpAndSettle();
    await _type(t, 'sign-in-email', _email);
    await _type(t, 'sign-in-password', 'password-123');
    await t.tap(find.byKey(const Key('sign-in-submit')));
    await t.pumpAndSettle();
    await settle(t);
    await t.pumpAndSettle();
    expect(find.byKey(const Key('owner-ok')), findsOneWidget);
    await t.tap(find.byKey(const Key('owner-ok')));
    await t.pumpAndSettle();
    await settle(t);
    expect(r.auth.currentUserId, isNull);
    expect(r.remote.upsertCalls, 0);
    await t.runAsync(() async {
      expect(await r.db.select(r.db.places).get(), hasLength(1));
      final owner = await (r.db.select(r.db.meta)..where((m) => m.key.equals(SyncService.ownerKey))).getSingle();
      expect(owner.value, 'uid-other');
    });
    await r.close(t);
  });

  testWidgets('sync timing: 5 s after a write; offline retries with backoff', (t) async {
    final r = await _Rig.open(t, signedIn: 'uid-a');
    r.remote.offline = true;
    await r.repo.setStatus('MYS', PlaceStatus.been);
    await settle(t);
    await t.pump(const Duration(seconds: 4));
    expect(r.remote.upsertCalls, 0, reason: 'debounced');
    await t.pump(const Duration(seconds: 1));
    await settle(t);
    expect(r.c.status, SyncStatus.offline);

    r.remote.offline = false;
    await t.pump(const Duration(seconds: 5)); // first retry after 5 s
    await settle(t);
    expect(r.remote.rows.keys, ['place:MYS']);
    expect(r.c.status, SyncStatus.synced);
    await r.close(t);
  });

  testWidgets('config missing: bootstrap gives no account; Settings has no Account card', (t) async {
    final s = (await t.runAsync(() => bootstrap(
          openDb: AppDb.memory,
          loadCountriesJson: () async => File('assets/geo/countries.v1.json').readAsStringSync(),
          loadCentersJson: () async => '{}',
        )))!;
    expect(s.account, isNull);
    await t.pumpWidget(host(s, const SettingsTab()));
    await settle(t);
    expect(find.byKey(const Key('account-sign-in')), findsNothing);
    expect(find.text('Account'), findsNothing);
    await t.pumpWidget(const SizedBox());
    await closeDb(t, s.db);
  });
}
