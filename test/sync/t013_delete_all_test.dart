// T-013: repo.deleteAll() soft vs hard. Signed-in flag = meta 'owner_user_id' (SyncService.ownerKey, set by syncNow).
import 'package:flutter_test/flutter_test.dart';
import 'package:summit_tracker/data/data.dart';

import 'sync_fakes.dart';

const uA = '00000000-0000-4000-8000-00000000000a';

void main() {
  test('owned (signed in) rows: soft delete + dirty; next sync deletes them on the server', () async {
    final remote = FakeRemote();
    final dev = await Device.open(remote);
    addTearDown(dev.db.close);
    await dev.repo.setStatus('MYS', PlaceStatus.been);
    await dev.repo.setStatus('JPN', PlaceStatus.lived);
    await dev.repo.setAreaStatus('MYS_01', 'MYS', PlaceStatus.been);
    await dev.sync.syncNow(uA);
    expect(await dev.repo.dirtyRows(), isEmpty);

    await dev.repo.deleteAll();
    final rows = await dev.db.select(dev.db.places).get();
    expect(rows, hasLength(2), reason: 'tombstones stay until synced');
    expect(rows.every((p) => p.deletedAt != null && p.dirty), isTrue);
    final marks = await dev.db.select(dev.db.areaMarks).get();
    expect(marks.every((m) => m.deletedAt != null && m.dirty), isTrue);
    expect(await dev.repo.list(), isEmpty);

    await dev.sync.syncNow(uA);
    expect(remote.rows.values.every((r) => r.deletedAt != null), isTrue);
    expect(remote.rows.keys, unorderedEquals(['place:MYS', 'place:JPN']));
  });

  test('pure guest rows: hard delete', () async {
    final dev = await Device.open(FakeRemote());
    addTearDown(dev.db.close);
    await dev.repo.setStatus('MYS', PlaceStatus.been);
    await dev.repo.setAreaStatus('MYS_01', 'MYS', PlaceStatus.been);
    await dev.repo.deleteAll();
    expect(await dev.db.select(dev.db.places).get(), isEmpty);
    expect(await dev.db.select(dev.db.areaMarks).get(), isEmpty);
  });
}
