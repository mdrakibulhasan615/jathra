// T-010 part a: MapSession, CountryEdit, SettingsService, probe setStatuses.
import 'dart:async';

import 'package:drift/native.dart' show SqliteException;
import 'package:flutter/foundation.dart' show ValueListenable, debugPrint;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/app/app_scope.dart';
import 'package:summit_tracker/app/bootstrap.dart';
import 'package:summit_tracker/app/map/country_edit.dart';
import 'package:summit_tracker/app/map/map_tab.dart';
import 'package:summit_tracker/app/safe_error.dart';
import 'package:summit_tracker/app/map/map_session.dart';
import 'package:summit_tracker/app/settings/settings_service.dart';
import 'package:summit_tracker/data/data.dart';
import 'package:summit_tracker/m0/country_layer.dart';
import 'package:summit_tracker/m0/map_probe.dart';
import 'package:summit_tracker/m0/mapbox_probe.dart';
import 'package:summit_tracker/m0/maplibre_probe.dart';
import 'package:summit_tracker/m0/status_colors.dart';

class FakeProbe extends MapProbe {
  final taps = StreamController<String>.broadcast();
  final err = ValueNotifier<String?>(null);
  Map<String, Status> marks = const {};
  final focused = <List<double>>[];
  bool? globe;
  bool disposed = false;

  @override
  void setProjection(bool g) => globe = g;
  @override
  void setStatuses(Map<String, Status> s) => marks = Map.of(s);
  @override
  void focus(double lon, double lat, double zoom) =>
      focused.add([lon, lat, zoom]);
  @override
  Stream<String> get onCountryTap => taps.stream;
  @override
  ValueListenable<String?> get error => err;
  @override
  Widget build(BuildContext context) =>
      SizedBox.expand(key: Key('fake-$hashCode'));
  @override
  void dispose() => disposed = true;
}

/// Records calls. Other repository methods are not used here.
class FakeRepo implements PlacesRepository {
  final calls = <String>[];
  Object? failWith;

  @override
  Future<void> setStatus(
    String id,
    PlaceStatus s, {
    int? year,
    int? visits,
    String? notes,
  }) async {
    if (failWith != null) throw failWith!;
    calls.add('set $id ${s.name} y=$year v=$visits n=$notes');
  }

  @override
  Future<void> clear(String id) async {
    calls.add('clear $id');
    row = null;
  }

  Place? row;
  final marks = StreamController<Map<String, PlaceStatus>>.broadcast();

  @override
  Future<Place?> get(String id) async => row;

  @override
  Stream<Map<String, PlaceStatus>> watchStatuses() => marks.stream;

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  group('MapSession', () {
    late FakeProbe flat;
    late List<FakeProbe> globes;
    late MapSession s;

    var disposed = false;

    setUp(() {
      flat = FakeProbe();
      globes = [];
      disposed = false;
      s = MapSession(
        flatFactory: () => flat,
        globeFactory: () {
          final g = FakeProbe();
          globes.add(g);
          return g;
        },
        knownIds: {'MYS', 'JPN'},
      );
    });
    tearDown(() {
      if (!disposed) s.dispose();
    });

    test('globe factory is not called before the first toggle', () {
      expect(flat.globe, isFalse);
      s.setMarks({'MYS': PlaceStatus.been});
      expect(globes, isEmpty);
      s.toggleGlobe();
      s.toggleGlobe();
      s.toggleGlobe();
      expect(globes, hasLength(1));
      expect(globes.single.globe, isTrue);
      s.dispose();
      disposed = true;
      expect([flat.disposed, globes.single.disposed], [true, true]);
    });

    test('marks go to the flat probe; a new probe gets the stored map', () {
      s.setMarks({
        'MYS': PlaceStatus.been,
        'JPN': PlaceStatus.unmarked,
        'FRA': PlaceStatus.wishlist,
      });
      expect(flat.marks, {'MYS': Status.been, 'FRA': Status.wishlist});
      s.toggleGlobe();
      expect(globes.single.marks, {'MYS': Status.been, 'FRA': Status.wishlist});
      s.setMarks({'JPN': PlaceStatus.lived});
      expect(globes.single.marks, {'JPN': Status.lived});
      expect(flat.marks, {
        'JPN': Status.lived,
      }, reason: 'switch back shows the same marks');
    });

    test('tap: only known codes from the active probe', () async {
      final got = <String>[];
      final sub = s.onTap.listen(got.add);
      flat.taps.add('MYS');
      flat.taps.add('ZZZ'); // not in the countries table
      await Future<void>.delayed(Duration.zero);
      s.toggleGlobe();
      flat.taps.add('JPN'); // flat is hidden now
      globes.single.taps.add('JPN');
      await Future<void>.delayed(Duration.zero);
      expect(got, ['MYS', 'JPN']);
      await sub.cancel();
    });

    test('error and focus follow the active probe', () {
      flat.err.value = 'flat broken';
      expect(s.error.value, 'flat broken');
      s.toggleGlobe();
      expect(s.error.value, isNull);
      globes.single.err.value = 'Mapbox token missing.';
      expect(s.error.value, 'Mapbox token missing.');
      s.focus(101.7, 3.1, 4);
      expect(globes.single.focused, [
        [101.7, 3.1, 4.0],
      ]);
      expect(flat.focused, isEmpty);
    });
  });

  group('CountryEdit', () {
    late FakeRepo repo;
    final errors = <Object>[];
    setUp(() {
      repo = FakeRepo();
      errors.clear();
    });

    test(
      'clear drops pending details: no stale values after a new status',
      () async {
        final e = CountryEdit(repo, 'MYS', null, onError: errors.add);
        await e.details(year: 2019, visits: 3, notes: 'old');
        expect(await e.clear(), isTrue);
        await e.setStatus(PlaceStatus.lived);
        expect(repo.calls, ['clear MYS', 'set MYS lived y=null v=1 n=null']);
      },
    );

    test('new entry: first status saves visits 1', () async {
      final e = CountryEdit(repo, 'MYS', null, onError: errors.add);
      await e.setStatus(PlaceStatus.been);
      await e.setStatus(PlaceStatus.lived);
      expect(repo.calls, [
        'set MYS been y=null v=1 n=null',
        'set MYS lived y=null v=null n=null',
      ]);
    });

    test('details before a status wait; no unmarked row', () async {
      final e = CountryEdit(
        repo,
        'MYS',
        PlaceStatus.unmarked,
        onError: errors.add,
      );
      await e.details(year: 2020);
      await e.details(visits: 3);
      await e.details(notes: 'KL');
      expect(repo.calls, isEmpty);
      await e.setStatus(PlaceStatus.wishlist);
      await e.details(notes: '');
      expect(repo.calls, [
        'set MYS wishlist y=2020 v=3 n=KL',
        'set MYS wishlist y=null v=null n=',
      ]);
    });

    test(
      'existing entry: details write at once; clear drops pending',
      () async {
        final e = CountryEdit(
          repo,
          'MYS',
          PlaceStatus.been,
          onError: errors.add,
        );
        await e.details(year: 2021);
        await e.clear();
        await e.details(visits: 5); // no status now: waits
        expect(repo.calls, ['set MYS been y=2021 v=null n=null', 'clear MYS']);
        expect(e.status, isNull);
      },
    );

    test(
      'a repository error goes to onError; later writes still run',
      () async {
        final e = CountryEdit(
          repo,
          'MYS',
          PlaceStatus.been,
          onError: errors.add,
        );
        repo.failWith = ArgumentError('year is out of range');
        await e.details(year: 1800);
        repo.failWith = null;
        await e.details(visits: 2);
        expect(errors.single, isA<ArgumentError>());
        expect(repo.calls, ['set MYS been y=null v=2 n=null']);
      },
    );
  });

  test('SettingsService round trip', () async {
    final db = AppDb.memory();
    addTearDown(db.close);
    final s = SettingsService(db);
    expect(
      [await s.includeTerritories, await s.quickPickDone, await s.themeMode],
      [false, false, ThemeMode.system],
    );
    await s.setIncludeTerritories(true);
    await s.setQuickPickDone(true);
    await s.setThemeMode(ThemeMode.dark);
    final again = SettingsService(db);
    expect(
      [
        await again.includeTerritories,
        await again.quickPickDone,
        await again.themeMode,
      ],
      [true, true, ThemeMode.dark],
    );
    await s.setIncludeTerritories(false);
    expect(await again.includeTerritories, isFalse);
  });

  test('Status.fromPlace is the reverse of toPlaceStatus', () {
    for (final s in Status.values) {
      expect(Status.fromPlace(s.toPlaceStatus()), s);
    }
  });

  test('probes: setStatuses replaces the whole map (no device)', () {
    for (final p in [MapLibreProbe(), MapboxProbe()]) {
      p.setStatuses({'MYS': Status.been, 'JPN': Status.lived});
      p.setStatuses({'FRA': Status.wishlist});
      final st = p is MapLibreProbe ? p.statuses : (p as MapboxProbe).statuses;
      expect(st, {'FRA': Status.wishlist});
      expect(fillColorExpression(st, Brightness.light), [
        'match',
        ['get', 'iso3'],
        ['FRA'],
        hexOf(statusColor(Status.wishlist, Brightness.light)),
        hexOf(statusColor(Status.unmarked, Brightness.light)),
      ]);
      p.focus(1, 2, 3); // no map yet: no-op, no throw
      p.dispose();
    }
  });

  testWidgets('map tab: marks repaint the map; tap opens the sheet and saves', (
    t,
  ) async {
    final repo = FakeRepo();
    final flat = FakeProbe();
    final db = AppDb.memory();
    final session = MapSession(
      flatFactory: () => flat,
      globeFactory: FakeProbe.new,
      knownIds: {'MYS'},
    );
    addTearDown(session.dispose);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AppScope(
            services: AppServices(
              db: db,
              repo: repo,
              guest: GuestService(db),
              settings: SettingsService(db),
              countryNames: {'MYS': 'Malaysia'},
            ),
            child: MapTab(session: session),
          ),
        ),
      ),
    );
    repo.marks.add({'MYS': PlaceStatus.been});
    await t.pump();
    expect(flat.marks, {'MYS': Status.been});

    flat.taps.add('MYS');
    await t.pumpAndSettle();
    final sheet = find.byKey(const Key('country-sheet-MYS'));
    expect(
      find.descendant(of: sheet, matching: find.text('Malaysia')),
      findsOneWidget,
    );
    await t.tap(find.descendant(of: sheet, matching: find.text('Lived')));
    await t.pump();
    expect(repo.calls, ['set MYS lived y=null v=1 n=null']);
    await db.close();
  });

  testWidgets('map tab: Clear closes the sheet; reopen saves no stale values', (
    t,
  ) async {
    final repo = FakeRepo();
    final flat = FakeProbe();
    final db = AppDb.memory();
    final session = MapSession(
      flatFactory: () => flat,
      globeFactory: FakeProbe.new,
      knownIds: {'MYS'},
    );
    addTearDown(session.dispose);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AppScope(
            services: AppServices(
              db: db,
              repo: repo,
              guest: GuestService(db),
              settings: SettingsService(db),
              countryNames: {'MYS': 'Malaysia'},
            ),
            child: MapTab(session: session),
          ),
        ),
      ),
    );
    final now = DateTime.utc(2026);
    repo.row = Place(
      id: 'place:MYS',
      countryId: 'MYS',
      status: PlaceStatus.been,
      year: 2019,
      visitCount: 3,
      notes: 'old',
      createdAt: now,
      updatedAt: now,
      dirty: false,
    );
    final sheet = find.byKey(const Key('country-sheet-MYS'));
    flat.taps.add('MYS');
    await t.pumpAndSettle();
    expect(
      find.descendant(of: sheet, matching: find.text('2019')),
      findsOneWidget,
    );
    await t.tap(find.descendant(of: sheet, matching: find.text('Clear')));
    await t.pumpAndSettle();
    expect(sheet, findsNothing, reason: 'the sheet closes after Clear');
    expect(repo.calls, ['clear MYS']);

    flat.taps.add('MYS');
    await t.pumpAndSettle();
    expect(
      find.descendant(of: sheet, matching: find.text('2019')),
      findsNothing,
    );
    await t.tap(find.descendant(of: sheet, matching: find.text('Lived')));
    await t.pump();
    expect(repo.calls.last, 'set MYS lived y=null v=1 n=null');
    await db.close();
  });

  group('safeError (privacy)', () {
    test('SqliteException: code only, no message or parameters', () {
      final e = SqliteException(
        extendedResultCode: 19,
        message: 'secret',
        causingStatement: 'UPDATE places SET notes = ?',
        parametersToStatement: ['secret'],
      );
      expect('$e', contains('secret'), reason: 'the raw text leaks');
      expect(safeError(e), 'SqliteException(19)');
    });
    test('other errors: type only', () {
      expect(safeError(ArgumentError('secret')), 'ArgumentError');
      expect(safeError(StateError('secret')), 'StateError');
      expect(safeError(null), 'Null');
    });
  });

  for (final err in <Object>[
    SqliteException(
      extendedResultCode: 19,
      message: 'secret',
      parametersToStatement: ['secret'],
    ),
    ArgumentError('secret'),
  ]) {
    testWidgets(
      'map tab: a failed save logs and shows no user data (${err.runtimeType})',
      (t) async {
        final logs = <String?>[];
        final old = debugPrint;
        debugPrint = (String? m, {int? wrapWidth}) => logs.add(m);
        addTearDown(() => debugPrint = old);
        final repo = FakeRepo()..failWith = err;
        final flat = FakeProbe();
        final db = AppDb.memory();
        final session = MapSession(
          flatFactory: () => flat,
          globeFactory: FakeProbe.new,
          knownIds: {'MYS'},
        );
        addTearDown(session.dispose);
        await t.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: AppScope(
                services: AppServices(
                  db: db,
                  repo: repo,
                  guest: GuestService(db),
                  settings: SettingsService(db),
                  countryNames: {'MYS': 'Malaysia'},
                ),
                child: MapTab(session: session),
              ),
            ),
          ),
        );
        flat.taps.add('MYS');
        await t.pumpAndSettle();
        final sheet = find.byKey(const Key('country-sheet-MYS'));
        await t.tap(find.descendant(of: sheet, matching: find.text('Been')));
        await t.pump();
        await t.pump();
        final snack = find.descendant(
          of: find.byType(SnackBar),
          matching: find.byType(Text),
        );
        expect(snack, findsOneWidget);
        expect(t.widget<Text>(snack).data, isNot(contains('secret')));
        expect(logs, isNotEmpty);
        expect(logs.join(' '), isNot(contains('secret')));
        await db.close();
      },
    );
  }

  test('flat MapLibre map: pan and zoom only, no rotate, no tilt', () {
    const m = MapLibreProbe.flatMovements;
    expect([m.pan, m.zoom, m.rotate, m.pitch], [true, true, false, false]);
  });
}
