// T-021: world shapes, quick pick logic and gate, back-up banner wiring, share flow.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show FontLoader;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/app/bootstrap.dart' show AppServices;
import 'package:summit_tracker/app/map/map_session.dart';
import 'package:summit_tracker/app/map/map_tab.dart';
import 'package:summit_tracker/app/quick_pick/quick_pick_logic.dart';
import 'package:summit_tracker/app/quick_pick/quick_pick_screen.dart';
import 'package:summit_tracker/app/search/country_search.dart' show fold;
import 'package:summit_tracker/app/settings/settings_service.dart';
import 'package:summit_tracker/app/share/share_card.dart';
import 'package:summit_tracker/app/share/share_flow.dart';
import 'package:summit_tracker/app/share/share_page.dart';
import 'package:summit_tracker/data/data.dart';
import 'package:summit_tracker/design/design.dart' show AppButton;

import '../data/data_helpers.dart';
import 'fakes.dart';
import 't020_logic_test.dart' show closeDb, host, meta, services, settle;

const _tinyShapes = '{"v":1,"scale":10,"shapes":{"AAA":[[0,0,100,0,100,100]],"BBB":[]}}';

/// Fake repo for the apply-fail path: one empty marks event, every save fails.
class _FailRepo extends FakeRepo {
  _FailRepo() {
    failWith = StateError('disk full');
  }

  @override
  Stream<Map<String, PlaceStatus>> watchStatuses() => Stream.value(const {});
}

/// Drift `.first` needs real time to finish (its cancel), so fake pumps alone do not load the page.
Future<void> waitFor(WidgetTester t, Finder f) async {
  for (var i = 0; i < 50 && f.evaluate().isEmpty; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await t.pump();
  }
  expect(f, findsWidgets);
}

void main() {
  // Real fonts: the test font is wider and overflows the fixed-size card.
  setUpAll(() async {
    final f = FontLoader('Inter');
    for (final n in ['Regular', 'Medium', 'SemiBold']) {
      f.addFont(Future.value(ByteData.sublistView(File('fonts/Inter-$n.ttf').readAsBytesSync())));
    }
    await f.load();
  });

  group('parseWorldShapes', () {
    test('valid', () {
      final s = parseWorldShapes(_tinyShapes);
      expect(s.keys, ['AAA', 'BBB']);
      expect(s['AAA']!.single, Int32List.fromList([0, 0, 100, 0, 100, 100]));
      expect(s['BBB'], isEmpty);
    });
    test('bad version or odd ring throws FormatException', () {
      for (final bad in [
        '{"v":2,"scale":10,"shapes":{}}',
        '{"v":1,"scale":10,"shapes":{"AAA":[[0,0,1]]}}',
        '{"v":1,"scale":10,"shapes":{"AAA":[[0,0,1.5,2]]}}',
        '[]',
      ]) {
        expect(() => parseWorldShapes(bad), throwsFormatException, reason: bad);
      }
    });
    test('asset: keys = countries minus ATA; values in range', () {
      final rows = jsonDecode(File('assets/geo/countries.v1.json').readAsStringSync()) as List;
      final s = parseWorldShapes(File('assets/geo/world_simple.v1.json').readAsStringSync());
      expect(s.keys.toSet(), {for (final r in rows) (r as Map)['iso3']}..remove('ATA'));
      for (final rings in s.values) {
        for (final r in rings) {
          for (var i = 0; i < r.length; i += 2) {
            expect(r[i], inInclusiveRange(-1800, 1800));
            expect(r[i + 1], inInclusiveRange(-900, 900));
          }
        }
      }
    });
  });

  test('quickPickSections: 197 rows, 6 sections, A-Z, no territories, no ATA', () async {
    final db = await memDb(countries: File('assets/geo/countries.v1.json').readAsStringSync());
    final s = quickPickSections(await db.select(db.countries).get());
    final names = [for (final c in s) c.continent];
    expect(names, hasLength(6));
    expect(names, [...names]..sort());
    final ids = [for (final c in s) for (final r in c.rows) r.iso3];
    expect(ids, hasLength(197));
    expect(ids, isNot(contains('ATA')));
    expect(ids, isNot(contains('GRL')), reason: 'territory');
    for (final c in s) {
      final n = [for (final r in c.rows) fold(r.name)];
      expect(n, [...n]..sort());
    }
    // Accents and lower case sort as plain letters.
    final africa = [for (final r in s.firstWhere((c) => c.continent == 'Africa').rows) r.iso3];
    expect(africa.indexOf('STP'), lessThan(africa.indexOf('SEN')));
    expect(africa.indexOf('SWZ'), lessThan(africa.indexOf('ETH')));
    await db.close();
  });

  test('applyQuickPick: new ids become Been; existing marks stay', () async {
    final db = await memDb(countries: fullFixture());
    final repo = DriftPlacesRepository(db);
    await repo.setStatus('u001', PlaceStatus.lived, year: 2001, notes: 'home');
    await repo.setStatus('u002', PlaceStatus.wishlist, notes: 'later');
    expect(await applyQuickPick(repo, {'u003', 'u001', 'u002', 'u000'}), 2);
    expect((await repo.get('u000'))!.status, PlaceStatus.been);
    expect((await repo.get('u003'))!.status, PlaceStatus.been);
    final lived = (await repo.get('u001'))!;
    expect((lived.status, lived.year, lived.notes), (PlaceStatus.lived, 2001, 'home'));
    final wish = (await repo.get('u002'))!;
    expect((wish.status, wish.notes), (PlaceStatus.wishlist, 'later'));
    await db.close();
  });

  group('first-run gate', () {
    Widget gate(AppServices s, bool done) =>
        host(s, FirstRunGate(quickPickDone: done, shell: (_) => const Text('shell')));

    testWidgets('flag false -> quick pick; Skip -> flag true -> shell; next start -> shell', (t) async {
      final db = await memDb(countries: fullFixture());
      final s = services(db, DriftPlacesRepository(db));
      await t.pumpWidget(gate(s, await s.settings.quickPickDone));
      await settle(t);
      expect(find.byKey(const Key('quick-pick-skip')), findsOneWidget);
      expect(find.text('shell'), findsNothing);

      await t.tap(find.byKey(const Key('quick-pick-skip')));
      await settle(t);
      expect(find.text('shell'), findsOneWidget);
      expect(await meta(db, 'quick_pick_done'), 'true');

      await t.pumpWidget(const SizedBox());
      await t.pumpWidget(gate(s, await SettingsService(db).quickPickDone));
      expect(find.text('shell'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      await closeDb(t, db);
    });

    testWidgets('Done adds the ticks as Been, then the shell', (t) async {
      final db = await memDb(countries: fullFixture());
      final repo = DriftPlacesRepository(db);
      await t.pumpWidget(gate(services(db, repo), false));
      await waitFor(t, find.byKey(const Key('quick-pick-u002')));
      // Africa is the first section; u002 is its first row.
      await t.tap(find.byKey(const Key('quick-pick-u002')));
      await t.pump();
      await t.tap(find.byKey(const Key('quick-pick-done')));
      await settle(t);
      expect(find.text('shell'), findsOneWidget);
      expect((await repo.get('u002'))!.status, PlaceStatus.been);
      expect(await meta(db, 'quick_pick_done'), 'true');
      await t.pumpWidget(const SizedBox());
      await closeDb(t, db);
    });

    testWidgets('apply fails: SnackBar, page stays, flag stays false', (t) async {
      final db = await memDb(countries: fullFixture());
      await t.pumpWidget(gate(services(db, _FailRepo()), false));
      await waitFor(t, find.byKey(const Key('quick-pick-u002')));
      await t.tap(find.byKey(const Key('quick-pick-u002')));
      await t.pump();
      await t.tap(find.byKey(const Key('quick-pick-done')));
      await settle(t);
      expect(find.text('Not saved. Try again.'), findsOneWidget);
      expect(find.text('shell'), findsNothing);
      expect(await meta(db, 'quick_pick_done'), isNull);
      await t.pumpWidget(const SizedBox());
      await closeDb(t, db);
    });
  });

  testWidgets('back-up banner: 10 rule, Not now, 20, Coming soon, deleteAll', (t) async {
    final db = await memDb(countries: fullFixture());
    final repo = DriftPlacesRepository(db);
    final session = MapSession(flatFactory: FakeProbe.new, globeFactory: FakeProbe.new, knownIds: const {});
    addTearDown(session.dispose);
    await t.pumpWidget(host(services(db, repo), MapTab(session: session)));
    var n = 0;
    Future<void> markTo(int total) async {
      for (; n < total; n++) {
        await repo.setStatus('u${n.toString().padLeft(3, '0')}', PlaceStatus.been);
      }
      await settle(t);
      await t.pump(const Duration(milliseconds: 400)); // banner entrance
    }

    final banner = find.byKey(const Key('backup-banner'));
    await markTo(9);
    expect(banner, findsNothing);
    await markTo(10);
    expect(banner, findsOneWidget);
    expect(find.text('Coming soon'), findsOneWidget);
    expect(t.widget<AppButton>(find.byKey(const Key('backup-back-up'))).onPressed, isNull);

    await t.tap(find.byKey(const Key('backup-not-now')));
    await settle(t);
    expect(banner, findsNothing);
    await markTo(19);
    expect(banner, findsNothing);
    await markTo(20);
    expect(banner, findsOneWidget);

    await repo.deleteAll();
    n = 0;
    await markTo(9);
    expect(banner, findsNothing);
    await markTo(10);
    expect(banner, findsOneWidget, reason: 'deleteAll resets the 10 rule');

    await t.pumpWidget(const SizedBox());
    await closeDb(t, db);
  });

  group('share', () {
    testWidgets('captureCard returns a 1080 px wide PNG', (t) async {
      final key = GlobalKey();
      await t.pumpWidget(
        MaterialApp(
          home: Center(
            child: RepaintBoundary(
              key: key,
              child: ShareCard(
                shapes: parseWorldShapes(_tinyShapes),
                statuses: const {'AAA': PlaceStatus.been},
                text: const StatsText(countries: '1 of 197', percent: '<1%', continents: '1 of 6'),
              ),
            ),
          ),
        ),
      );
      final png = (await t.runAsync(() => captureCard(key)))!;
      expect(png.sublist(0, 4), [0x89, 0x50, 0x4E, 0x47]);
      // IHDR width, big-endian at byte 16.
      expect(ByteData.sublistView(png).getUint32(16), 1080);
    });

    Future<void> openShare(WidgetTester t, AppDb db, ShareFn share) async {
      await t.pumpWidget(
        host(services(db, DriftPlacesRepository(db)), SharePage(loadShapes: () async => _tinyShapes, share: share)),
      );
      await waitFor(t, find.byType(ShareCard));
      expect(t.widget<AppButton>(find.byKey(const Key('share-button'))).onPressed, isNotNull);
      // toImage hangs in the fake zone: press Share in the real zone (same handler as a tap).
      await t.runAsync(() async {
        t.widget<ShareView>(find.byType(ShareView)).onShare!();
        await Future<void>.delayed(const Duration(milliseconds: 500));
      });
      await settle(t);
    }

    testWidgets('Share calls ShareFn once with PNG bytes', (t) async {
      final db = await memDb(countries: fullFixture());
      final got = <Uint8List>[];
      await openShare(t, db, (png) async => got.add(png));
      expect(got, hasLength(1));
      expect(got.single.sublist(0, 4), [0x89, 0x50, 0x4E, 0x47]);
      await t.pumpWidget(const SizedBox());
      await closeDb(t, db);
    });

    testWidgets('share error shows the fixed SnackBar', (t) async {
      final db = await memDb(countries: fullFixture());
      await openShare(t, db, (_) async => throw StateError('no sheet'));
      expect(find.text('Image not shared. Try again.'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      await closeDb(t, db);
    });

    testWidgets('bad asset shows the error state', (t) async {
      final db = await memDb(countries: fullFixture());
      await t.pumpWidget(
        host(services(db, DriftPlacesRepository(db)), SharePage(loadShapes: () async => '{}', share: (_) async {})),
      );
      await waitFor(t, find.text('Map image not made. Try again later.'));
      await t.pumpWidget(const SizedBox());
      await closeDb(t, db);
    });
  });
}
