// T-037 (tester, written first): MountainPage deletes a climb with photos.
// Contract: AppServices.photos store (signed in = account.userId != null) lists photos by place_id 'peak:Q..';
//   Photo.climbId links a photo to its climb. Delete flow: dialog (count, Cancel first) -> store.delete for each photo of
//   THAT climb (store removes storage objects, then the row) -> only then peaks.deleteClimb.
//   Photo delete error: climb is kept, GlassBanner "Could not delete photos. Try again.".
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/app/account/sync_controller.dart';
import 'package:summit_tracker/app/bootstrap.dart' show AppServices;
import 'package:summit_tracker/app/mountains/mountain_page.dart';
import 'package:summit_tracker/app/settings/settings_service.dart';
import 'package:summit_tracker/data/data.dart';
import 'package:summit_tracker/design/design.dart';
import 'package:summit_tracker/photos/photo_store.dart';
import 'package:summit_tracker/sync/sync.dart';

import '../data/peaks_helpers.dart';
import '../sync/sync_fakes.dart';
import 'fakes.dart';
import 'helpers.dart';

/// Records how many climbs still exist when each photo delete runs.
class _Store extends FakePhotoStore {
  _Store(this.climbsLeft);
  final Future<int> Function() climbsLeft;
  final climbsAtDelete = <int>[];
  @override
  Future<void> delete(Photo photo) async {
    climbsAtDelete.add(await climbsLeft());
    return super.delete(photo);
  }
}

Photo _photo(String id, String? climbId) => Photo(
      id: id, placeId: pA, path: 'u/$id.jpg', thumbPath: 'u/${id}_t.jpg', bytes: 1, width: 1, height: 1,
      createdAt: DateTime(2026), climbId: climbId);

void main() {
  setUpAll(loadAppFont);

  late AppDb db;
  late AppServices s;
  late _Store store;
  late String older, newer;

  Future<void> open(WidgetTester t) async {
    t.view.physicalSize = const Size(400, 1400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    db = AppDb.memory();
    addTearDown(db.close);
    await t.runAsync(() async {
      await PeaksRef.load(db, assetJson: peaksFixtureV1());
      final repo = DriftPlacesRepository(db);
      final auth = FakeAuth()..currentUserId = 'uid-a';
      final c = SyncController(auth: auth, sync: SyncService(repo, FakeRemote(), db), repo: repo, email: () => 'a@example.invalid');
      s = AppServices(db: db, repo: repo, guest: GuestService(db), settings: SettingsService(db),
          countryNames: const {...testNames, 'NPL': 'Nepal', 'CHN': 'China', 'CHE': 'Switzerland'}, account: c, photos: null);
      older = (await s.peaks.addClimb(pA, year: 2018)).id;
      newer = (await s.peaks.addClimb(pA, year: 2024)).id;
    });
    store = _Store(() async => (await s.peaks.climbsFor(pA)).length)
      ..photos.addAll([_photo('p1', older), _photo('p2', older), _photo('p3', newer)]);
    s = AppServices(db: db, repo: s.repo, guest: s.guest, settings: s.settings, countryNames: s.countryNames, account: s.account, photos: store);
    await t.pumpWidget(host(s, Builder(builder: (c) => TextButton(
      onPressed: () => Navigator.of(c).push(MountainPage.route(pA)), child: const Text('open')))));
    await t.tap(find.text('open'));
    await _settle(t);
  }

  Future<void> openDeleteOfOlder(WidgetTester t) async {
    await t.tap(find.byIcon(Ph.dotsThree).last); // older climb is the second row
    await _settle(t);
    await t.tap(find.text('Delete climb').last);
    await _settle(t);
  }

  testWidgets('dialog counts that climb photos; Cancel is first, focused, and deletes nothing', (t) async {
    await open(t);
    await openDeleteOfOlder(t);
    expect(find.textContaining('also deletes its 2 photos'), findsOneWidget);
    final cancel = find.text('Cancel'), del = find.text('Delete climb').last;
    expect(t.getTopLeft(cancel).dy < t.getTopLeft(del).dy, isTrue, reason: 'Cancel before Delete');
    expect(t.widget<AppButton>(find.ancestor(of: cancel, matching: find.byType(AppButton)).first).autofocus, isTrue);
    await t.tap(cancel);
    await _settle(t);
    expect(store.calls.where((c) => c.startsWith('delete')), isEmpty);
    expect((await t.runAsync(() => s.peaks.climbsFor(pA)))!.length, 2);
  });

  testWidgets('confirm: photos of that climb deleted first (climb still present), then the climb; other photos stay', (t) async {
    await open(t);
    await openDeleteOfOlder(t);
    await t.tap(find.text('Delete climb').last);
    await _settle(t);
    expect(store.calls.where((c) => c.startsWith('delete')), ['delete p1', 'delete p2']);
    expect(store.climbsAtDelete, [2, 2], reason: 'photos go before the climb row');
    expect(store.photos.map((p) => p.id), ['p3']);
    final left = await t.runAsync(() => s.peaks.climbsFor(pA));
    expect(left!.map((c) => c.id), [newer]);
  });

  testWidgets('storage error: climb kept, message shown', (t) async {
    await open(t);
    store.failDelete = const PhotoOffline();
    await openDeleteOfOlder(t);
    await t.tap(find.text('Delete climb').last);
    await _settle(t);
    expect((await t.runAsync(() => s.peaks.climbsFor(pA)))!.length, 2, reason: 'climb kept');
    expect(find.text('Could not delete photos. Try again.'), findsOneWidget);
  });
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await t.pump(const Duration(milliseconds: 100));
  }
  await t.pumpAndSettle();
}
