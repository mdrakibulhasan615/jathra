// T-034 tests first: climbs + peak wishlist sync (NFR-01), same rules as places (T-011).
// API the Builder writes (package:summit_tracker/sync/sync.dart exports remote_store.dart):
//  class RemoteClimb {   // one row of public.climbs (the session user)
//    const RemoteClimb({required String id, required String peakId, required int year, int? month, int? day,
//      String? route, String? partners, String? notes, required DateTime createdAt, required DateTime updatedAt,
//      DateTime? deletedAt, DateTime? serverUpdatedAt});   // + final fields of the same names
//  }
//  class RemoteWish {    // one row of public.peak_wishlist
//    const RemoteWish({required String peakId, required DateTime createdAt, required DateTime updatedAt,
//      DateTime? deletedAt, DateTime? serverUpdatedAt});
//  }
//  RemoteStore adds:
//    Future<void> upsertClimbs(List<RemoteClimb> rows);     // on (user_id, id); server drops not-newer rows
//    Future<List<RemoteClimb>> pullClimbsSince(DateTime? since, {int limit = 500});  // server_updated_at > since, asc
//    Future<void> upsertWishlist(List<RemoteWish> rows);    // on (user_id, peak_id)
//    Future<List<RemoteWish>> pullWishlistSince(DateTime? since, {int limit = 500});
//  SyncService (constructor unchanged; reads/writes db.climbs and db.wishlist directly):
//    static const climbsCursorKey = 'sync_cursor_climbs'; static const wishlistCursorKey = 'sync_cursor_wishlist';
//    syncNow: push dirty climbs + wishlist rows (then not dirty), pull both like places (newer wins, applied rows clean).
//    _claim: local climbs/wishlist rows count as local rows for OwnerMismatch.
//    hasUnsynced: also any dirty climb or wishlist row. clearLocal: also deletes climbs, wishlist and both cursors.
//  DriftPeaksRepository: static const maxRoute = 200, maxPartners = 300 (server CHECK same); addClimb throws
//    ArgumentError above them.
import 'package:flutter_test/flutter_test.dart';
import 'package:summit_tracker/app/account/sync_controller.dart';
import 'package:summit_tracker/data/data.dart';
import 'package:summit_tracker/sync/sync.dart';

import '../data/data_helpers.dart';
import '../data/peaks_helpers.dart';
import 'sync_fakes.dart';

const uA = '00000000-0000-4000-8000-00000000000a';
const uB = '00000000-0000-4000-8000-00000000000b';

void main() {
  late FakeRemote remote;
  late Device dev;
  late DriftPeaksRepository peaks;

  setUp(() async {
    remote = FakeRemote();
    dev = await Device.open(remote);
    await PeaksRef.load(dev.db, assetJson: peaksFixtureV1());
    peaks = DriftPeaksRepository(dev.db, now: fakeClock(DateTime.utc(2026, 3, 1)));
  });
  tearDown(() => dev.db.close());

  Future<List<Climb>> allClimbs() => dev.db.select(dev.db.climbs).get();
  Future<List<WishlistEntry>> allWishes() => dev.db.select(dev.db.wishlist).get();

  RemoteClimb rc(String id, String peak, DateTime at, {DateTime? deletedAt, String? notes}) => RemoteClimb(
      id: id, peakId: peak, year: 2020, notes: notes, createdAt: at, updatedAt: at, deletedAt: deletedAt);

  test('guest climbs and wishlist upload after sign-in; all fields; rows clean', () async {
    final c = await peaks.addClimb(pA, year: 2019, month: 3, day: 7, route: 'South Col', partners: 'Tenzing', notes: 'n');
    await peaks.addToWishlist(pB);

    await dev.sync.syncNow(uA);
    final r = remote.climbs[c.id]!;
    expect([r.peakId, r.year, r.month, r.day, r.route, r.partners, r.notes], [pA, 2019, 3, 7, 'South Col', 'Tenzing', 'n']);
    expect(r.createdAt, c.createdAt);
    expect(r.updatedAt, c.updatedAt);
    expect(remote.wishes.keys, [pB]);
    expect((await allClimbs()).every((x) => !x.dirty), isTrue);
    expect((await allWishes()).every((x) => !x.dirty), isTrue);
    expect(await dev.sync.hasUnsynced(), isFalse);
  });

  test('no duplicates: second sync sends nothing, pull-back adds no local rows', () async {
    await peaks.addClimb(pA, year: 2019);
    await peaks.addClimb(pA, year: 2021); // repeat climb of one peak = two rows
    await peaks.addToWishlist(pB);
    await dev.sync.syncNow(uA);
    await dev.sync.syncNow(uA);
    expect(remote.upsertedClimbs, 2);
    expect(remote.upsertedWishes, 1);
    expect(remote.climbs, hasLength(2));
    expect(await allClimbs(), hasLength(2));
    expect(await allWishes(), hasLength(1));
  });

  test('soft delete syncs: climb tombstone and wishlist removal reach the server', () async {
    final c = await peaks.addClimb(pA, year: 2019);
    await peaks.addToWishlist(pB);
    await dev.sync.syncNow(uA);

    await peaks.deleteClimb(c.id);
    await peaks.removeFromWishlist(pB);
    expect(await dev.sync.hasUnsynced(), isTrue);
    await dev.sync.syncNow(uA);
    expect(remote.climbs[c.id]!.deletedAt, isNotNull);
    expect(remote.wishes[pB]!.deletedAt, isNotNull);
    expect(await dev.sync.hasUnsynced(), isFalse);
  });

  test('first climb clears wishlist: the wishlist tombstone syncs too', () async {
    await peaks.addToWishlist(pA);
    await dev.sync.syncNow(uA);
    await peaks.addClimb(pA, year: 2020);
    await dev.sync.syncNow(uA);
    expect(remote.wishes[pA]!.deletedAt, isNotNull);
  });

  test('pull: rows of another device arrive clean; tombstones apply', () async {
    final t = DateTime.utc(2026, 4, 1);
    remote.seedClimb(rc('c-remote', pC, t, notes: 'other phone'));
    remote.seedWish(RemoteWish(peakId: pD, createdAt: t, updatedAt: t));
    await dev.sync.syncNow(uA);
    final got = (await peaks.climbsFor(pC)).single;
    expect([got.id, got.notes, got.dirty], ['c-remote', 'other phone', false]);
    expect(await peaks.isWishlisted(pD), isTrue);
    expect(await dev.meta(SyncService.climbsCursorKey), isNotNull);
    expect(await dev.meta(SyncService.wishlistCursorKey), isNotNull);

    final t2 = t.add(const Duration(days: 1));
    remote.seedClimb(rc('c-remote', pC, t2, deletedAt: t2));
    remote.seedWish(RemoteWish(peakId: pD, createdAt: t, updatedAt: t2, deletedAt: t2));
    await dev.sync.syncNow(uA);
    expect(await peaks.climbsFor(pC), isEmpty);
    expect(await peaks.isWishlisted(pD), isFalse);
  });

  test('a newer dirty local edit is not overwritten by an older server row', () async {
    final c = await peaks.addClimb(pA, year: 2019, notes: 'local');
    remote.seedClimb(rc(c.id, pA, DateTime.utc(2025, 1, 1), notes: 'old server'));
    await dev.sync.syncNow(uA);
    expect((await peaks.climbsFor(pA)).single.notes, 'local');
    expect(remote.climbs[c.id]!.notes, 'local');
  });

  test('offline push: no silent loss, rows stay dirty, next sync sends them', () async {
    await peaks.addClimb(pA, year: 2019);
    await peaks.addToWishlist(pB);
    remote.offline = true;
    await expectLater(dev.sync.syncNow(uA), throwsA(isA<FakeOffline>()));
    expect((await allClimbs()).single.dirty, isTrue);
    expect((await allWishes()).single.dirty, isTrue);
    remote.offline = false;
    await dev.sync.syncNow(uA);
    expect(remote.climbs, hasLength(1));
    expect(remote.wishes, hasLength(1));
  });

  test('owner mismatch: local climbs of account A block a sync as B', () async {
    await peaks.addClimb(pA, year: 2019);
    await dev.sync.syncNow(uA);
    final remoteB = FakeRemote();
    await expectLater(SyncService(dev.repo, remoteB, dev.db).syncNow(uB), throwsA(isA<OwnerMismatch>()));
    expect(remoteB.upsertedClimbs, 0);
    expect(await dev.meta(SyncService.ownerKey), uA);
  });

  test('owner mismatch: a wishlist row alone also blocks', () async {
    await peaks.addToWishlist(pB);
    await dev.sync.syncNow(uA);
    await expectLater(SyncService(dev.repo, FakeRemote(), dev.db).syncNow(uB), throwsA(isA<OwnerMismatch>()));
  });

  test('hasUnsynced sees a dirty climb alone', () async {
    await dev.sync.syncNow(uA);
    expect(await dev.sync.hasUnsynced(), isFalse);
    await peaks.addClimb(pA, year: 2019);
    expect(await dev.sync.hasUnsynced(), isTrue);
  });

  test('sign-out count: unsynced climbs and wishlist rows, tombstones too', () async {
    final account = SyncController(auth: FakeAuth(), sync: dev.sync, repo: dev.repo);
    final c = await peaks.addClimb(pA, year: 2019);
    await peaks.addToWishlist(pB);
    expect(await account.unsyncedCount(), 2);
    await dev.sync.syncNow(uA);
    await peaks.deleteClimb(c.id);
    expect(await account.unsyncedCount(), 1);
  });

  test('clearLocal deletes climbs, wishlist and their cursors; peaks stay', () async {
    await peaks.addClimb(pA, year: 2019);
    await peaks.addToWishlist(pB);
    await dev.sync.syncNow(uA);
    await dev.sync.clearLocal();
    expect(await allClimbs(), isEmpty);
    expect(await allWishes(), isEmpty);
    expect(await dev.meta(SyncService.climbsCursorKey), isNull);
    expect(await dev.meta(SyncService.wishlistCursorKey), isNull);
    expect(await dev.db.select(dev.db.peaks).get(), isNotEmpty);
  });

  test('two devices: a climb from phone 1 appears on phone 2', () async {
    final c = await peaks.addClimb(pA, year: 2019, route: 'NE ridge');
    await dev.sync.syncNow(uA);
    final dev2 = await Device.open(remote);
    addTearDown(dev2.db.close);
    await dev2.sync.syncNow(uA);
    final got = await dev2.db.select(dev2.db.climbs).get();
    expect(got.single.id, c.id);
    expect(got.single.route, 'NE ridge');
    expect(remote.climbs, hasLength(1));
  });

  test('repo: route and partners max length (same as server CHECK)', () async {
    expect(DriftPeaksRepository.maxRoute, 200);
    expect(DriftPeaksRepository.maxPartners, 300);
    await peaks.addClimb(pA, year: 2019, route: 'r' * 200, partners: 'p' * 300);
    expect(() => peaks.addClimb(pA, year: 2019, route: 'r' * 201), throwsArgumentError);
    expect(() => peaks.addClimb(pA, year: 2019, partners: 'p' * 301), throwsArgumentError);
  });
}
