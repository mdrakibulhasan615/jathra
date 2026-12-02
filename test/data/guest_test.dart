// T-009 guest tests. Assumed API:
//  GuestService(AppDb): Future<String> guestId; Future<int> entryCount (live places + live area marks);
//  Future<bool> shouldPromptBackup({required bool signedIn}); Future<void> dismissBackupPrompt()
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:summit_tracker/data/data.dart';

import 'data_helpers.dart';

final _uuidV4 = RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$');

void main() {
  late AppDb db;
  late DriftPlacesRepository repo;
  late GuestService guest;

  setUp(() {
    db = AppDb.memory();
    repo = DriftPlacesRepository(db, now: fakeClock());
    guest = GuestService(db);
  });
  tearDown(() => db.close());

  Future<void> fill(int to) async {
    for (var i = await guest.entryCount; i < to; i++) {
      await repo.setStatus('C${i.toString().padLeft(2, '0')}', PlaceStatus.been);
    }
  }

  test('guest id is a UUID v4 and stable in one session', () async {
    final id = await guest.guestId;
    expect(id, matches(_uuidV4));
    expect(await GuestService(db).guestId, id);
  });

  test('guest id survives reopening the file DB', () async {
    final dir = await Directory.systemTemp.createTemp('t009_guest');
    addTearDown(() => dir.delete(recursive: true));
    final f = File('${dir.path}/app.sqlite');
    final a = AppDb.file(f);
    final id = await GuestService(a).guestId;
    await a.close();
    final b = AppDb.file(f);
    addTearDown(b.close);
    expect(await GuestService(b).guestId, id);
  });

  test('entryCount counts live places and live area marks, not deleted', () async {
    await repo.setStatus('MYS', PlaceStatus.been);
    await repo.setStatus('JPN', PlaceStatus.been);
    await repo.setAreaStatus('MYS_01', 'MYS', PlaceStatus.been);
    expect(await guest.entryCount, 3);
    await repo.clear('JPN');
    await repo.clearArea('MYS_01');
    expect(await guest.entryCount, 1);
  });

  group('shouldPromptBackup', () {
    test('9 entries: no', () async {
      await fill(9);
      expect(await guest.shouldPromptBackup(signedIn: false), isFalse);
    });
    test('10 entries: yes', () async {
      await fill(10);
      expect(await guest.shouldPromptBackup(signedIn: false), isTrue);
    });
    test('signed in: no', () async {
      await fill(10);
      expect(await guest.shouldPromptBackup(signedIn: true), isFalse);
    });
    test('after dismiss at 10: no at 10 and at 19, yes at 20', () async {
      await fill(10);
      await guest.dismissBackupPrompt();
      expect(await guest.shouldPromptBackup(signedIn: false), isFalse);
      await fill(19);
      expect(await guest.shouldPromptBackup(signedIn: false), isFalse);
      await fill(20);
      expect(await guest.shouldPromptBackup(signedIn: false), isTrue);
    });
    test('dismissed again at 20: no until 30, yes at 30', () async {
      await fill(10);
      await guest.dismissBackupPrompt();
      await fill(20);
      await guest.dismissBackupPrompt();
      expect(await guest.shouldPromptBackup(signedIn: false), isFalse);
      await fill(29);
      expect(await guest.shouldPromptBackup(signedIn: false), isFalse);
      await fill(30);
      expect(await guest.shouldPromptBackup(signedIn: false), isTrue);
    });
    test('dismiss state survives reopening the file DB', () async {
      final dir = await Directory.systemTemp.createTemp('t009_dismiss');
      addTearDown(() => dir.delete(recursive: true));
      final f = File('${dir.path}/app.sqlite');
      final a = AppDb.file(f);
      final r = DriftPlacesRepository(a, now: fakeClock());
      for (var i = 0; i < 10; i++) {
        await r.setStatus('C$i', PlaceStatus.been);
      }
      await GuestService(a).dismissBackupPrompt();
      await a.close();
      final b = AppDb.file(f);
      addTearDown(b.close);
      expect(await GuestService(b).shouldPromptBackup(signedIn: false), isFalse);
    });
  });
}
