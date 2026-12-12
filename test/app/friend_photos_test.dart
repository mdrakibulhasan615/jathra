// T-050 share photos with friends: viewer switch, friend photo card, report flow. Fakes only.
import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/app/account/export.dart';
import 'package:summit_tracker/app/account/sync_controller.dart';
import 'package:summit_tracker/app/friends/friend_profile_view.dart';
import 'package:summit_tracker/app/friends/report_dialog.dart';
import 'package:summit_tracker/data/data.dart';
import 'package:summit_tracker/design/design.dart';
import 'package:summit_tracker/photos/photo_gallery.dart';
import 'package:summit_tracker/photos/photo_store.dart';
import 'package:summit_tracker/social/friends_remote.dart';
import 'package:summit_tracker/sync/sync.dart';

import '../sync/sync_fakes.dart';
import 'fakes.dart';
import 'friends_fakes.dart';
import 'helpers.dart';

const _a = 'uid-email';

Finder _button(String label) => find.widgetWithText(AppButton, label);
final _report = find.byKey(const Key('photo-viewer-report'));
final _viewerClose = find.bySemanticsLabel('Close photo');

Future<void> _wait(WidgetTester t) async {
  await settle(t);
  await t.pump(const Duration(milliseconds: 500));
  await settle(t);
}

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pump();
  await t.tap(f);
  await _wait(t);
}

class _Rig {
  _Rig(this.db, this.auth, this.friends, this.c);
  final AppDb db;
  final FakeAuth auth;
  final FakeFriendsRemote friends;
  final SyncController c;

  static Future<_Rig> open(WidgetTester t, PhotoStore? store, {double width = 360}) async {
    t.view.physicalSize = Size(width, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final db = AppDb.memory();
    await db.into(db.peaks).insert(PeaksCompanion.insert(id: 'peak:Q2', name: 'Kinabalu', height: 4095, lat: 0, lon: 0));
    final repo = DriftPlacesRepository(db);
    final auth = FakeAuth()..currentUserId = _a;
    final friends = FakeFriendsRemote(auth)..friendProfiles['id-erin'] = const FriendProfile(username: 'erin');
    final c = SyncController(auth: auth, sync: SyncService(repo, FakeRemote(), db), repo: repo)..start();
    await t.pumpWidget(MaterialApp(
      theme: buildTheme(),
      builder: (ctx, w) => MediaQuery(data: MediaQuery.of(ctx).copyWith(disableAnimations: true), child: w!),
      home: const Scaffold(),
    ));
    unawaited(Navigator.of(t.element(find.byType(Scaffold))).push(MaterialPageRoute<void>(
      builder: (_) => FriendProfileView(
        userId: 'id-erin',
        username: 'erin',
        account: c,
        remote: friends,
        peaks: DriftPeaksRepository(db),
        countryNames: testNames,
        photos: store,
      ),
    )));
    await _wait(t);
    return _Rig(db, auth, friends, c);
  }

  Future<void> close(WidgetTester t) async {
    c.dispose();
    await t.pumpWidget(const SizedBox());
    await closeDb(t, db);
  }
}

FakePhotoStore _two() => FakePhotoStore()
  ..shared['id-erin'] = [
    FakePhotoStore.make('a', visibility: PhotoVisibility.friends),
    FakePhotoStore.make('b', placeId: 'peak:Q2', visibility: PhotoVisibility.friends),
  ];

/// Opens the viewer for one own photo through the gallery deck.
Future<void> _openOwn(WidgetTester t, FakePhotoStore store) async {
  await t.pumpWidget(MaterialApp(
    theme: buildTheme(),
    builder: (ctx, w) => MediaQuery(data: MediaQuery.of(ctx).copyWith(disableAnimations: true), child: w!),
    home: Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(top: 280),
        child: PhotoGallery(placeId: 'place:MYS', store: store, onAdd: (_) async => false),
      ),
    ),
  ));
  await t.pumpAndSettle();
  await t.tap(find.byKey(const Key('photo-a'))); // expand
  await t.pumpAndSettle();
  await t.tap(find.byKey(const Key('photo-a'))); // open
  await t.pumpAndSettle();
}

GlassToggle _toggle(WidgetTester t) => t.widget<GlassToggle>(find.byType(GlassToggle));

void main() {
  setUpAll(loadAppFont);

  group('owner viewer', () {
    FakePhotoStore one() {
      final s = FakePhotoStore()..photos.add(FakePhotoStore.make('a'));
      s.broken.addAll([s.photos.first.path, s.photos.first.thumbPath]); // no network in tests
      return s;
    }

    testWidgets('switch shares and unshares; the value survives a reopen; delete stays', (t) async {
      final s = one();
      await _openOwn(t, s);
      expect(find.text('Only you can see this photo.'), findsOneWidget);
      expect(find.byKey(const Key('photo-viewer-delete')), findsOneWidget);
      expect(_report, findsNothing);
      await t.tap(find.text('Share with friends'));
      await t.pumpAndSettle();
      expect(find.text('Friends can see this photo.'), findsOneWidget);
      await t.tap(_viewerClose);
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('photo-a')));
      await t.pumpAndSettle();
      expect(_toggle(t).value, isTrue);
      await t.tap(find.text('Share with friends'));
      await t.pumpAndSettle();
      expect(s.calls.where((c) => c.startsWith('setVisibility')),
          ['setVisibility a friends', 'setVisibility a private']);
    });

    testWidgets('disabled while saving; a failure keeps the value', (t) async {
      final gate = Completer<void>();
      final s = one()
        ..visibilityGate = gate
        ..failVisibility = const PhotoUploadFailed();
      await _openOwn(t, s);
      await t.tap(find.text('Share with friends'));
      await t.pump();
      expect(_toggle(t).onChanged, isNull);
      gate.complete();
      await t.pumpAndSettle();
      expect(_toggle(t).value, isFalse);
      expect(find.text('Not saved. Try again.'), findsOneWidget);
    });
  });

  group('friend photos card', () {
    testWidgets('grid with count and labels; short links; 3 columns, 5 when wide', (t) async {
      final h = t.ensureSemantics();
      final s = _two()..broken.add('u/a_t.jpg');
      final r = await _Rig.open(t, s);
      expect(find.text('Photos (2)'), findsOneWidget);
      expect(find.bySemanticsLabel('Photo 1 of 2, Malaysia, could not load'), findsOneWidget);
      expect(find.bySemanticsLabel('Photo 2 of 2, Kinabalu'), findsOneWidget);
      expect(s.expiries, [const Duration(minutes: 15)]);
      expect((t.widget<GridView>(find.byType(GridView)).gridDelegate as SliverGridDelegateWithFixedCrossAxisCount).crossAxisCount, 3);
      await r.close(t);
      h.dispose();
    });

    testWidgets('5 columns from 600 px', (t) async {
      final r = await _Rig.open(t, _two(), width: 700);
      expect((t.widget<GridView>(find.byType(GridView)).gridDelegate as SliverGridDelegateWithFixedCrossAxisCount).crossAxisCount, 5);
      await r.close(t);
    });

    testWidgets('empty text; no card without a store', (t) async {
      var r = await _Rig.open(t, FakePhotoStore());
      expect(find.text('@erin has not shared any photos yet.'), findsOneWidget);
      await r.close(t);
      r = await _Rig.open(t, null);
      expect(find.textContaining('Photos'), findsNothing);
      await r.close(t);
    });

    testWidgets('failure keeps the profile; retry loads', (t) async {
      final s = _two()..failShared = const SocketException('x');
      final r = await _Rig.open(t, s);
      expect(find.text('Photos did not load.'), findsOneWidget);
      expect(find.text('Countries'), findsOneWidget);
      s.failShared = null;
      await _tap(t, _button('Try again'));
      expect(find.text('Photos (2)'), findsOneWidget);
      await r.close(t);
    });

    testWidgets('offline text', (t) async {
      final r = await _Rig.open(t, _two()..failShared = const PhotoOffline());
      expect(find.text('No connection. Try again when you are online.'), findsOneWidget);
      await r.close(t);
    });
  });

  group('friend viewer and report', () {
    Future<void> openReport(WidgetTester t) async {
      await _tap(t, find.byKey(const Key('friend-photo-a')));
      await _tap(t, _report);
    }

    testWidgets('report: no delete, no switch; sent once, then the button is gone', (t) async {
      final r = await _Rig.open(t, _two());
      await _tap(t, find.byKey(const Key('friend-photo-a')));
      expect(find.byKey(const Key('photo-viewer-delete')), findsNothing);
      expect(find.text('Share with friends'), findsNothing);
      await _tap(t, _report);
      expect(find.text('We check the report. This user is not blocked.'), findsOneWidget);
      await _tap(t, find.text('Spam'));
      await _tap(t, _button('Report'));
      expect(r.friends.calls.where((c) => c.startsWith('reportPhoto')), ['reportPhoto $_a a spam -']);
      expect(find.text('Report sent.'), findsOneWidget);
      expect(_report, findsNothing);
      expect(r.friends.count('block'), 0);
      await r.close(t);
    });

    testWidgets('hidden photo: not available', (t) async {
      final r = await _Rig.open(t, _two());
      r.friends.failReportPhoto = const FriendRequestException(FriendRequestError.notFound);
      await openReport(t);
      await _tap(t, find.text('Spam'));
      await _tap(t, _button('Report'));
      expect(find.text('This photo is not available.'), findsOneWidget);
      await r.close(t);
    });

    testWidgets('account switch closes the dialog, viewer and profile; no report', (t) async {
      final r = await _Rig.open(t, _two());
      await openReport(t);
      await _tap(t, find.text('Spam'));
      await r.auth.signInGoogle();
      await _wait(t);
      expect(find.byType(ReportDialog), findsNothing);
      expect(_report, findsNothing);
      expect(find.byType(FriendProfileView), findsNothing);
      expect(r.friends.count('reportPhoto'), 0);
      expect(t.takeException(), isNull);
      await r.close(t);
    });
  });

  test('export lists the visibility', () {
    final m = buildExport(
      exportedAt: DateTime.utc(2026),
      places: const [],
      areaMarks: const [],
      settings: const {},
      photos: [FakePhotoStore.make('a', visibility: PhotoVisibility.friends), FakePhotoStore.make('b')],
    );
    expect([for (final p in m['photos']! as List) (p as Map)['visibility']], ['friends', 'private']);
  });
}
