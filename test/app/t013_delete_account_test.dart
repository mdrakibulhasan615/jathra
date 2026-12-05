// T-013 account deletion order (written first). API: see t013_fakes.dart.
// Order: list + remove all photo objects under <uid>/ -> rpc delete_account -> wipe local rows (hard) -> sign out.
// Any failure: the error reaches the caller and no later step runs.
import 'package:flutter_test/flutter_test.dart';
import 'package:summit_tracker/app/account/sync_controller.dart';
import 'package:summit_tracker/data/data.dart';

import '../sync/sync_fakes.dart';
import 't013_fakes.dart';

const uid = '00000000-0000-4000-8000-00000000000a';
const other = '00000000-0000-4000-8000-00000000000b';

class _Rig {
  _Rig(this.dev, this.server, this.auth, this.c);
  final Device dev;
  final FakeAccountRemote server;
  final LoggingAuth auth;
  final SyncController c;

  Future<int> placeRows() async => (await dev.db.select(dev.db.places).get()).length;
  Future<int> areaRows() async => (await dev.db.select(dev.db.areaMarks).get()).length;
}

Future<_Rig> _rig({int ownObjects = 4}) async {
  final dev = await Device.open(FakeRemote());
  addTearDown(dev.db.close);
  final server = FakeAccountRemote();
  for (var i = 0; i < ownObjects; i++) {
    server.objects.add('$uid/${i.toString().padLeft(4, '0')}.jpg');
  }
  server.objects.add('$other/keep.jpg');
  final auth = LoggingAuth(server.log)..currentUserId = uid;
  await dev.repo.setStatus('MYS', PlaceStatus.been, year: 2020, notes: 'n');
  await dev.repo.setAreaStatus('MYS_01', 'MYS', PlaceStatus.been);
  await dev.sync.syncNow(uid); // owner = uid
  await dev.repo.setStatus('JPN', PlaceStatus.lived); // one unsynced row too
  final c = SyncController(auth: auth, sync: dev.sync, repo: dev.repo, accountRemote: server);
  return _Rig(dev, server, auth, c);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('removes every own object (paged) before rpc; wipes local and signs out after rpc', () async {
    final r = await _rig(ownObjects: 250); // > 2 pages of 100
    int? rowsAtRpc;
    String? signedInAtRpc;
    r.server.onRpc = () async {
      expect(r.server.objects.where((n) => n.startsWith('$uid/')), isEmpty, reason: 'all objects gone before rpc');
      rowsAtRpc = await r.placeRows();
      signedInAtRpc = r.auth.currentUserId;
    };

    await r.c.deleteAccount();

    expect(r.server.log.where((e) => e == 'list').length, greaterThan(1), reason: 'paged list');
    expect(r.server.log.where((e) => e == 'rpc').length, 1);
    final rpcAt = r.server.log.indexOf('rpc');
    expect(r.server.log.lastIndexOf('remove'), lessThan(rpcAt));
    expect(r.server.log.indexOf('signOut'), greaterThan(rpcAt));
    expect(rowsAtRpc, 2, reason: 'local wipe runs after rpc');
    expect(signedInAtRpc, uid, reason: 'sign-out runs after rpc');

    expect(r.server.objects, {'$other/keep.jpg'}, reason: 'other users objects stay');
    expect(await r.placeRows(), 0, reason: 'hard wipe, no tombstones');
    expect(await r.areaRows(), 0);
    expect(await r.dev.sync.owner(), isNull);
    expect(r.auth.currentUserId, isNull);
  });

  test('no photos: rpc still runs, then wipe and sign out', () async {
    final r = await _rig(ownObjects: 0);
    await r.c.deleteAccount();
    expect(r.server.log, isNot(contains('remove')), reason: 'nothing to remove');
    expect(r.server.log, containsAllInOrder(['list', 'rpc', 'signOut']));
    expect(await r.placeRows(), 0);
    expect(r.auth.currentUserId, isNull);
  });

  Future<void> expectNothingAfter(_Rig r, {required bool rpcCalled}) async {
    expect(r.server.log.contains('rpc'), rpcCalled);
    expect(r.server.log, isNot(contains('signOut')));
    expect(r.auth.currentUserId, uid, reason: 'still signed in');
    expect(await r.placeRows(), 2, reason: 'local data stays');
    expect(await r.areaRows(), 1);
    expect(await r.dev.sync.owner(), uid);
  }

  test('list fails: error surfaces, no remove, no rpc, local data stays', () async {
    final r = await _rig();
    r.server.failList = Exception('offline');
    await expectLater(r.c.deleteAccount(), throwsA(anything));
    expect(r.server.log, isNot(contains('remove')));
    await expectNothingAfter(r, rpcCalled: false);
  });

  test('remove fails: error surfaces, no rpc, local data stays', () async {
    final r = await _rig();
    r.server.failRemove = Exception('offline');
    await expectLater(r.c.deleteAccount(), throwsA(anything));
    await expectNothingAfter(r, rpcCalled: false);
  });

  test('rpc fails: error surfaces, no wipe, no sign-out', () async {
    final r = await _rig();
    r.server.failRpc = Exception('P0001');
    await expectLater(r.c.deleteAccount(), throwsA(anything));
    await expectNothingAfter(r, rpcCalled: true);
  });

  test('signed out: throws and calls no server step', () async {
    final r = await _rig();
    r.auth.currentUserId = null;
    await expectLater(r.c.deleteAccount(), throwsA(anything));
    expect(r.server.log, isEmpty);
    expect(await r.placeRows(), 2);
  });
}
