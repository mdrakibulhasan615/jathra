// T-028: Settings opens the quick pick again. Done saves ticks and pops; Back and Skip save nothing.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/app/quick_pick/quick_pick_screen.dart';
import 'package:summit_tracker/app/settings/settings_tab.dart';
import 'package:summit_tracker/data/data.dart';

import '../data/data_helpers.dart';
import 'helpers.dart';

/// The list load and the save run real DB work: give them real time.
Future<void> waitFor(WidgetTester t, Finder f, {bool gone = false}) async {
  for (var i = 0; i < 50 && f.evaluate().isEmpty != gone; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await t.pump(const Duration(milliseconds: 20)); // fake time too: route animations run
  }
  expect(f, gone ? findsNothing : findsOneWidget);
}

/// Holds each save until [gate] completes: the test presses Back while the save runs.
class _SlowRepo extends DriftPlacesRepository {
  _SlowRepo(super.db);

  final gate = Completer<void>();

  @override
  Future<void> setStatus(String countryId, PlaceStatus s, {int? year, int? visits, String? notes}) async {
    await gate.future;
    return super.setStatus(countryId, s, year: year, visits: visits, notes: notes);
  }
}

void main() {
  // Fixture: Africa sorts first, its first rows are u002, u008, u014.
  Future<(AppDb, PlacesRepository)> open(WidgetTester t, {bool slow = false}) async {
    final db = await memDb(countries: fullFixture());
    final repo = slow ? _SlowRepo(db) : DriftPlacesRepository(db);
    await DriftPlacesRepository(db).setStatus('u008', PlaceStatus.wishlist); // an old mark: must not change
    await t.pumpWidget(host(services(db, repo), const SettingsTab()));
    await settle(t);
    await t.tap(find.byKey(const Key('bulk-add')));
    await t.tap(find.byKey(const Key('bulk-add')), warnIfMissed: false); // double tap: one page only
    await waitFor(t, find.byKey(const Key('quick-pick-u002')));
    await t.pump(const Duration(milliseconds: 500)); // the push animation ends: a pop then animates
    expect(find.byType(QuickPickScreen), findsOneWidget);
    expect(find.byKey(const Key('quick-pick-locked-u008')), findsOneWidget);
    await t.tap(find.byKey(const Key('quick-pick-u002')));
    await t.tap(find.byKey(const Key('quick-pick-u014')));
    await t.pump();
    return (db, repo);
  }

  Future<void> closed(WidgetTester t, AppDb db, PlacesRepository repo, bool been) async {
    await waitFor(t, find.byType(QuickPickScreen), gone: true);
    await t.pump(const Duration(milliseconds: 500)); // let the route animations end
    expect(find.byType(SettingsTab), findsOneWidget);
    expect((await repo.get('u008'))?.status, PlaceStatus.wishlist);
    for (final id in ['u002', 'u014']) {
      expect((await repo.get(id))?.status, been ? PlaceStatus.been : null);
    }
    expect(await meta(db, 'quick_pick_done'), isNull); // the first-run flag is not written
    await t.pumpWidget(const SizedBox());
    await closeDb(t, db);
  }

  testWidgets('Done saves the ticks as Been and pops', (t) async {
    final (db, repo) = await open(t);
    await t.tap(find.byKey(const Key('quick-pick-done')));
    await closed(t, db, repo, true);
  });

  testWidgets('Back pops and saves nothing', (t) async {
    final (db, repo) = await open(t);
    await t.binding.handlePopRoute(); // system Back
    await closed(t, db, repo, false);
  });

  testWidgets('Done, then system Back during the save: one pop, ticks saved', (t) async {
    final (db, repo) = await open(t, slow: true);
    await t.tap(find.byKey(const Key('quick-pick-done')));
    await t.pump();
    await t.binding.handlePopRoute(); // system Back: the route starts its exit
    await t.pump(const Duration(milliseconds: 50));
    expect(find.byType(QuickPickScreen), findsOneWidget); // still mounted while it exits
    (repo as _SlowRepo).gate.complete(); // the save ends during the exit
    await closed(t, db, repo, true);
  });

  testWidgets('Cancel pops once and saves nothing', (t) async {
    final (db, repo) = await open(t);
    expect(find.text('Cancel'), findsOneWidget); // repeat mode: Cancel, not Skip
    await t.tap(find.byKey(const Key('quick-pick-skip')));
    await t.tap(find.byKey(const Key('quick-pick-skip')), warnIfMissed: false);
    await closed(t, db, repo, false);
  });
}
