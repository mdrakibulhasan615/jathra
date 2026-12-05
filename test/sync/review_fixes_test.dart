// T-011 review 1 fixes: a pulled future updated_at must not drop the next local edit;
// sync uses the uid of syncNow and stops when the live session is another account.
import 'package:flutter_test/flutter_test.dart';
import 'package:summit_tracker/data/data.dart';
import 'package:summit_tracker/sync/sync.dart';

import 'sync_fakes.dart';

const uA = '00000000-0000-4000-8000-00000000000a';
const uB = '00000000-0000-4000-8000-00000000000b';

class _BoundRemote extends FakeRemote implements UserBound {
  final bound = <String>[];
  @override
  void bindUser(String uid) => bound.add(uid);
}

void main() {
  test('a pulled future updated_at: the next local edit is newer and wins on the server', () async {
    final remote = FakeRemote();
    final dev = await Device.open(remote);
    addTearDown(dev.db.close);
    final future = DateTime.utc(2030, 1, 1); // another phone with a fast clock
    remote.seed(remotePlace('MYS', PlaceStatus.been, future));
    await dev.sync.syncNow(uA);
    expect((await dev.repo.get('MYS'))!.updatedAt, future);

    await dev.repo.setStatus('MYS', PlaceStatus.lived); // device clock is in 2026
    expect((await dev.repo.get('MYS'))!.updatedAt, future.add(const Duration(milliseconds: 1)));
    await dev.sync.syncNow(uA);
    expect(remote.rows['place:MYS']!.status, PlaceStatus.lived);

    await dev.repo.clear('MYS');
    await dev.sync.syncNow(uA);
    expect(remote.rows['place:MYS']!.deletedAt, isNotNull, reason: 'the delete wins too');
  });

  test('deleteAll after a pulled future time still sends tombstones that win', () async {
    final remote = FakeRemote();
    final dev = await Device.open(remote);
    addTearDown(dev.db.close);
    remote.seed(remotePlace('MYS', PlaceStatus.been, DateTime.utc(2030, 1, 1)));
    await dev.sync.syncNow(uA);
    await dev.repo.deleteAll();
    await dev.sync.syncNow(uA);
    expect(remote.rows['place:MYS']!.deletedAt, isNotNull);
  });

  test('the store is bound to the syncNow uid; another live session stops push and pull', () async {
    final remote = _BoundRemote()..seed(remotePlace('JPN', PlaceStatus.been, DateTime.utc(2026, 1, 1)));
    final auth = FakeAuth()..currentUserId = uB;
    final dev = await Device.open(remote);
    addTearDown(dev.db.close);
    final sync = SyncService(dev.repo, remote, dev.db, sessionUid: () => auth.currentUserId);
    await dev.repo.setStatus('MYS', PlaceStatus.been);

    await expectLater(sync.syncNow(uA), throwsA(isA<SessionChanged>()));
    expect(remote.upsertCalls, 0);
    expect(remote.pullArgs, isEmpty);
    expect(await dev.repo.dirtyRows(), hasLength(1));

    // The session changes during the push: the pull applies nothing.
    auth.currentUserId = uA;
    remote.onUpsert = (_) async => auth.currentUserId = uB;
    await expectLater(sync.syncNow(uA), throwsA(isA<SessionChanged>()));
    expect(remote.bound, [uA]);
    expect(await dev.repo.get('JPN'), isNull);
  });
}
