// T-011 tests first: two phones, one account, one FakeRemote. Scenarios: test/fixtures/sync_scenarios.json
// (supabase/tests/sync_scenarios.test.mjs runs the same file against the real trigger).
// API: SyncService.syncNow(uid) via Device (see sync_service_test.dart), RemoteStore/RemotePlace (see sync_fakes.dart).
// Each device edits offline first, then sync runs in both orders: first, second, first again.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:summit_tracker/data/data.dart';

import 'sync_fakes.dart';

const uid = '00000000-0000-4000-8000-00000000000a';

final Map<String, dynamic> scenarios =
    jsonDecode(File('test/fixtures/sync_scenarios.json').readAsStringSync()) as Map<String, dynamic>;

PlaceStatus status(String s) => PlaceStatus.values.byName(s);

Future<void> edit(Device d, List<dynamic> edits) async {
  for (final e in edits.cast<Map<String, dynamic>>()) {
    d.now = DateTime.parse(e['at'] as String);
    if (e['clear'] == true) {
      await d.repo.clear(e['country'] as String);
    } else {
      await d.repo.setStatus(e['country'] as String, status(e['status'] as String));
    }
  }
}

void main() {
  group('FakeRemote follows the server rule (same file as the PGlite test)', () {
    for (final s in (scenarios['server'] as List).cast<Map<String, dynamic>>()) {
      test(s['name'], () async {
        final remote = FakeRemote();
        for (final w in (s['writes'] as List).cast<Map<String, dynamic>>()) {
          final at = DateTime.parse(w['updated_at'] as String);
          final del = w['deleted_at'] == null ? null : DateTime.parse(w['deleted_at'] as String);
          await remote.upsertPlaces([remotePlace(w['country'] as String, status(w['status'] as String), at, deletedAt: del)]);
        }
        final expect_ = (s['expect'] as Map).cast<String, dynamic>();
        expect(remote.rows.keys.toSet(), {for (final c in expect_.keys) 'place:$c'});
        for (final e in expect_.entries) {
          final r = remote.rows['place:${e.key}']!;
          expect(r.status.name, e.value['status']);
          expect(r.updatedAt, DateTime.parse(e.value['updated_at'] as String));
          expect(r.deletedAt != null, e.value['deleted']);
        }
      });
    }
  });

  group('two devices, one account', () {
    for (final s in (scenarios['two_device'] as List).cast<Map<String, dynamic>>()) {
      for (final order in const [
        ['a', 'b'],
        ['b', 'a'],
      ]) {
        test('${order.join(' then ')}: ${s['name']}', () async {
          final remote = FakeRemote();
          final dev = {'a': await Device.open(remote), 'b': await Device.open(remote)};
          addTearDown(() async {
            for (final d in dev.values) {
              await d.db.close();
            }
          });
          await edit(dev['a']!, s['a'] as List);
          await edit(dev['b']!, s['b'] as List);

          for (final k in [...order, order.first]) {
            await dev[k]!.sync.syncNow(uid);
          }

          final expect_ = (s['expect'] as Map).cast<String, dynamic>();
          for (final k in ['a', 'b']) {
            final d = dev[k]!;
            expect(await d.repo.dirtyRows(), isEmpty, reason: '$k is clean');
            expect((await d.repo.list()).map((p) => p.countryId).toSet(),
                {for (final e in expect_.entries) if (e.value['deleted'] != true) e.key},
                reason: '$k live countries');
            for (final e in expect_.entries) {
              final p = await d.repo.get(e.key);
              if (e.value['deleted'] == true) {
                expect(p, isNull, reason: '$k ${e.key} deleted');
              } else {
                expect(p?.status.name, e.value['status'], reason: '$k ${e.key}');
              }
            }
          }
          for (final e in expect_.entries) {
            final r = remote.rows['place:${e.key}']!;
            expect(r.deletedAt != null, e.value['deleted'], reason: 'server ${e.key} deleted');
            if (e.value['status'] != null) expect(r.status.name, e.value['status'], reason: 'server ${e.key}');
          }
        });
      }
    }

    test('year and notes reach the other device', () async {
      final remote = FakeRemote();
      final a = await Device.open(remote);
      final b = await Device.open(remote);
      addTearDown(() async {
        await a.db.close();
        await b.db.close();
      });
      await a.repo.setStatus('MYS', PlaceStatus.been, year: 2021, visits: 3, notes: 'made-up note');
      await a.sync.syncNow(uid);
      await b.sync.syncNow(uid);
      final p = (await b.repo.get('MYS'))!;
      expect([p.status, p.year, p.visitCount, p.notes], [PlaceStatus.been, 2021, 3, 'made-up note']);
      expect(p.dirty, isFalse);
    });
  });
}
