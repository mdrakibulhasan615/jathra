// T-011 tests first: SyncService logic (push, pull, owner, tombstones, cursor, sign-out).
// API under test (package:summit_tracker/sync/sync.dart; RemoteStore and RemotePlace: see sync_fakes.dart):
//  class SyncService {
//    SyncService(PlacesRepository repo, RemoteStore remote, AppDb db);
//    static const ownerKey = 'owner_user_id';  // meta key: the uid that owns the local rows
//    static const cursorKey = 'sync_cursor';   // meta key: max server_updated_at pulled
//    /// 1) Owner: null -> set [userId] (guest data moves once). Same -> go on. Other uid and any
//    ///    local place row -> throw OwnerMismatch, push and pull nothing. Other uid, no rows -> take over.
//    /// 2) Push dirtyRows() as RemotePlace, then markSynced(ids, max pushed updatedAt).
//    /// 3) Pull pages of 500: first `since` = stored cursor - 2 min (null if none), next `since` = last
//    ///    row's serverUpdatedAt; stop on a short page. Apply a row unless local is dirty and newer.
//    ///    Applied rows are not dirty. Store the max serverUpdatedAt as the cursor.
//    /// A remote error goes to the caller unchanged; dirty rows stay dirty.
//    Future<void> syncNow(String userId);
//    Future<bool> hasUnsynced();     // any dirty place row
//    Future<void> clearLocal();      // sign-out: delete places, area marks, owner and cursor. guest_id stays.
//  }
//  class OwnerMismatch implements Exception { const OwnerMismatch(); }
//  Repo change: DriftPlacesRepository.deleteAll() writes dirty tombstones when meta owner_user_id is set
//  (guest: rows are removed, as before).
import 'package:flutter_test/flutter_test.dart';
import 'package:summit_tracker/data/data.dart';
import 'package:summit_tracker/sync/sync.dart';

import 'sync_fakes.dart';

const uA = '00000000-0000-4000-8000-00000000000a';
const uB = '00000000-0000-4000-8000-00000000000b';

void main() {
  late FakeRemote remote;
  late Device dev;

  setUp(() async {
    remote = FakeRemote();
    dev = await Device.open(remote);
  });
  tearDown(() => dev.db.close());

  test('guest data moves to the account once', () async {
    await dev.repo.setStatus('MYS', PlaceStatus.been, year: 2020, notes: 'n');
    await dev.repo.setStatus('THA', PlaceStatus.lived);
    expect(await dev.meta(SyncService.ownerKey), isNull);

    await dev.sync.syncNow(uA);
    expect(await dev.meta(SyncService.ownerKey), uA);
    expect(remote.rows.keys.toSet(), {'place:MYS', 'place:THA'});
    expect(remote.rows['place:MYS']!.year, 2020);
    expect(remote.rows['place:MYS']!.notes, 'n');
    expect(await dev.repo.dirtyRows(), isEmpty);
    expect(remote.upsertedRows, 2);

    await dev.sync.syncNow(uA);
    expect(remote.upsertedRows, 2, reason: 'clean rows are never sent again');
    expect(remote.rows, hasLength(2));
  });

  test('owner mismatch: other uid with local rows pushes and pulls nothing', () async {
    await dev.repo.setStatus('MYS', PlaceStatus.been);
    await dev.sync.syncNow(uA);
    await dev.repo.setStatus('THA', PlaceStatus.lived); // unsynced edit of user A

    final remoteB = FakeRemote()..seed(remotePlace('JPN', PlaceStatus.been, DateTime.utc(2026, 1, 1)));
    final syncB = SyncService(dev.repo, remoteB, dev.db);
    await expectLater(syncB.syncNow(uB), throwsA(isA<OwnerMismatch>()));
    expect(remoteB.upsertCalls, 0);
    expect(remoteB.pullArgs, isEmpty);
    expect(await dev.meta(SyncService.ownerKey), uA);
    expect((await dev.repo.list()).map((p) => p.countryId), ['MYS', 'THA']);
    expect((await dev.repo.dirtyRows()).map((p) => p.countryId), ['THA']);
  });

  test('other uid with no local rows takes over', () async {
    await dev.repo.setStatus('MYS', PlaceStatus.been);
    await dev.sync.syncNow(uA);
    await dev.sync.clearLocal();
    final remoteB = FakeRemote()..seed(remotePlace('JPN', PlaceStatus.lived, DateTime.utc(2026, 1, 1)));
    await SyncService(dev.repo, remoteB, dev.db).syncNow(uB);
    expect(await dev.meta(SyncService.ownerKey), uB);
    expect((await dev.repo.list()).map((p) => p.countryId), ['JPN']);
    expect(remoteB.rows.keys, ['place:JPN'], reason: 'user A rows never reach user B');
  });

  test('offline: the error goes to the caller, rows stay dirty, a later sync sends them', () async {
    await dev.repo.setStatus('MYS', PlaceStatus.been);
    remote.offline = true;
    await expectLater(dev.sync.syncNow(uA), throwsA(isA<FakeOffline>()));
    await dev.repo.setStatus('THA', PlaceStatus.wishlist); // offline edit
    expect((await dev.repo.dirtyRows()).map((p) => p.countryId).toSet(), {'MYS', 'THA'});
    expect(await dev.sync.hasUnsynced(), isTrue);

    remote.offline = false;
    await dev.sync.syncNow(uA);
    expect(remote.rows.keys.toSet(), {'place:MYS', 'place:THA'});
    expect(remote.rows['place:THA']!.status, PlaceStatus.wishlist);
    expect(await dev.sync.hasUnsynced(), isFalse);
  });

  test('an edit during the push stays dirty and the pull keeps it (local newer)', () async {
    await dev.repo.setStatus('MYS', PlaceStatus.been);
    remote.onUpsert = (_) async {
      remote.onUpsert = null;
      await dev.repo.setStatus('MYS', PlaceStatus.lived); // newer than the row on the wire
    };
    await dev.sync.syncNow(uA);
    expect(remote.rows['place:MYS']!.status, PlaceStatus.been, reason: 'the server got the old value');
    final local = await dev.repo.get('MYS');
    expect(local!.status, PlaceStatus.lived, reason: 'the pull must not overwrite a newer dirty row');
    expect(local.dirty, isTrue);

    await dev.sync.syncNow(uA);
    expect(remote.rows['place:MYS']!.status, PlaceStatus.lived);
    expect(await dev.repo.dirtyRows(), isEmpty);
  });

  test('pull: an older dirty local row takes the newer server row and is clean after', () async {
    dev.now = DateTime.utc(2026, 1, 10);
    await dev.repo.setStatus('MYS', PlaceStatus.been);
    remote.seed(remotePlace('MYS', PlaceStatus.lived, DateTime.utc(2026, 1, 20), year: 2019, notes: 'other phone'));
    await dev.sync.syncNow(uA);
    final p = (await dev.repo.get('MYS'))!;
    expect(p.status, PlaceStatus.lived);
    expect(p.year, 2019);
    expect(p.notes, 'other phone');
    expect(p.updatedAt, DateTime.utc(2026, 1, 20));
    expect(p.dirty, isFalse);
    expect(remote.rows['place:MYS']!.status, PlaceStatus.lived, reason: 'the server dropped the older push');
  });

  test('tombstones go both ways', () async {
    await dev.repo.setStatus('MYS', PlaceStatus.been);
    await dev.repo.setStatus('THA', PlaceStatus.been);
    await dev.sync.syncNow(uA);

    await dev.repo.clear('MYS'); // local delete -> server tombstone
    final t = DateTime.utc(2026, 3, 1);
    remote.seed(remotePlace('THA', PlaceStatus.been, t, deletedAt: t)); // remote delete -> local tombstone
    await dev.sync.syncNow(uA);

    expect(remote.rows['place:MYS']!.deletedAt, isNotNull);
    expect(await dev.repo.get('MYS'), isNull);
    expect(await dev.repo.get('THA'), isNull);
    final row = await (dev.db.select(dev.db.places)..where((p) => p.id.equals('place:THA'))).getSingle();
    expect(row.deletedAt, t, reason: 'kept as a tombstone, not removed');
    expect(row.dirty, isFalse);
  });

  test('a lost reply and a second push still give one server row', () async {
    await dev.repo.setStatus('MYS', PlaceStatus.been);
    remote.failAfterNextWrite = true;
    await expectLater(dev.sync.syncNow(uA), throwsA(isA<FakeOffline>()));
    expect(await dev.repo.dirtyRows(), hasLength(1), reason: 'no reply: the row stays dirty');

    await dev.sync.syncNow(uA);
    expect(remote.rows, hasLength(1));
    expect(remote.rows['place:MYS']!.status, PlaceStatus.been);
    expect(await dev.repo.dirtyRows(), isEmpty);
  });

  test('pull cursor: stored, 2 min overlap, late rows still arrive', () async {
    await dev.repo.setStatus('MYS', PlaceStatus.been);
    await dev.sync.syncNow(uA);
    expect(remote.pullArgs.first, isNull, reason: 'first pull starts from the beginning');
    final cursor = remote.serverClock; // last server time = the pushed MYS row
    expect(await dev.meta(SyncService.cursorKey), isNotNull);

    // A row that commits late: its server time is older than the cursor, but inside the overlap.
    remote.seed(remotePlace('THA', PlaceStatus.lived, DateTime.utc(2026, 1, 5)),
        serverAt: cursor.subtract(const Duration(minutes: 1)));
    remote.pullArgs.clear();
    await dev.sync.syncNow(uA);
    expect(remote.pullArgs.first, cursor.subtract(const Duration(minutes: 2)));
    expect((await dev.repo.get('THA'))?.status, PlaceStatus.lived);
  });

  test('pull pages of 500 until a short page', () async {
    var n = 0;
    final codes = <String>[
      for (var a = 0; a < 26 && n < 1100; a++)
        for (var b = 0; b < 26 && n < 1100; b++)
          for (var c = 0; c < 26 && n < 1100; c++, n++) String.fromCharCodes([65 + a, 65 + b, 65 + c]),
    ];
    for (final c in codes) {
      remote.seed(remotePlace(c, PlaceStatus.been, DateTime.utc(2026, 1, 1)));
    }
    await dev.sync.syncNow(uA);
    expect(remote.pullLimits, everyElement(500));
    expect(remote.pullArgs.length, greaterThanOrEqualTo(3));
    expect(await dev.repo.list(), hasLength(1100));
    expect(await dev.repo.dirtyRows(), isEmpty);
  });

  test('deleteAll when signed in sends tombstones; the guest deleteAll still removes rows', () async {
    await dev.repo.setStatus('MYS', PlaceStatus.been);
    await dev.repo.setStatus('THA', PlaceStatus.lived);
    await dev.sync.syncNow(uA);

    await dev.repo.deleteAll();
    expect(await dev.repo.list(), isEmpty);
    expect(await dev.sync.hasUnsynced(), isTrue);
    await dev.sync.syncNow(uA);
    expect(remote.rows.values.map((r) => r.deletedAt), everyElement(isNotNull));
    expect(await dev.repo.list(), isEmpty, reason: 'the pull must not bring the rows back');

    final guest = await Device.open(FakeRemote());
    await guest.repo.setStatus('MYS', PlaceStatus.been);
    await guest.repo.deleteAll();
    expect(await guest.db.select(guest.db.places).get(), isEmpty);
    await guest.db.close();
  });

  test('sign-out: warn on unsynced, then clear rows, owner and cursor; guest_id stays', () async {
    await dev.repo.setStatus('MYS', PlaceStatus.been);
    await dev.repo.setAreaStatus('MYS_01', 'MYS', PlaceStatus.been);
    await GuestService(dev.db).guestId;
    await dev.sync.syncNow(uA);
    expect(await dev.sync.hasUnsynced(), isFalse);
    await dev.repo.setStatus('THA', PlaceStatus.been);
    expect(await dev.sync.hasUnsynced(), isTrue, reason: 'the UI warns before sign-out');

    final guestId = await dev.meta('guest_id');
    await dev.sync.clearLocal();
    expect(await dev.db.select(dev.db.places).get(), isEmpty);
    expect(await dev.db.select(dev.db.areaMarks).get(), isEmpty);
    expect(await dev.meta(SyncService.ownerKey), isNull);
    expect(await dev.meta(SyncService.cursorKey), isNull);
    expect(await dev.meta('guest_id'), guestId);
    expect(await dev.sync.hasUnsynced(), isFalse);
  });
}
