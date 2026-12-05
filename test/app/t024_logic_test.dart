// T-024 tests first: map look setting, MapSession with three looks, green probe pitch, credits.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/app/map/map_session.dart';
import 'package:summit_tracker/app/map/maplibre_probe.dart';
import 'package:summit_tracker/app/map/status_colors.dart';
import 'package:summit_tracker/app/settings/credits_sheet.dart';
import 'package:summit_tracker/app/settings/settings_service.dart';
import 'package:summit_tracker/data/data.dart';

import '../data/data_helpers.dart';
import 'fakes.dart';
import 'helpers.dart';

void main() {
  group('SettingsService.mapLook', () {
    test('missing -> flat; round-trip for each look', () async {
      final db = await memDb();
      final s = SettingsService(db);
      expect(await s.mapLook, MapLook.flat);
      for (final l in MapLook.values.reversed) {
        await s.setMapLook(l);
        expect(await s.mapLook, l);
        expect(await meta(db, 'map_look'), l.name);
      }
      await db.close();
    });

    test('unknown stored value -> flat', () async {
      final db = await memDb();
      await setMeta(db, 'map_look', 'satellite');
      expect(await SettingsService(db).mapLook, MapLook.flat);
      await db.close();
    });
  });

  group('MapSession with three looks', () {
    late FakeProbe flat;
    late List<FakeProbe> globes, greens;
    late MapSession s;
    var disposed = false;

    MapSession make({MapLook initialLook = MapLook.flat}) => MapSession(
      flatFactory: () => flat,
      globeFactory: () => _rec(globes),
      greenFactory: () => _rec(greens),
      knownIds: {'MYS', 'JPN'},
      initialLook: initialLook,
    );

    setUp(() {
      flat = FakeProbe();
      globes = [];
      greens = [];
      disposed = false;
      s = make();
    });
    tearDown(() {
      if (!disposed) s.dispose();
    });

    test('start: flat, no globe or green probe made', () {
      expect(s.look.value, MapLook.flat);
      expect(s.active, same(flat));
      expect(globes, isEmpty);
      expect(greens, isEmpty);
    });

    test('green does not call the globe factory (no Mapbox start)', () {
      s.setLook(MapLook.green);
      expect(greens, hasLength(1));
      expect(globes, isEmpty);
      expect(s.active, same(greens.single));
      expect(s.look.value, MapLook.green);
    });

    test('green factory runs once; globe is made per visit and freed on leave (T-014)', () {
      for (final l in [MapLook.green, MapLook.globe, MapLook.flat, MapLook.green, MapLook.globe]) {
        s.setLook(l);
        expect(s.look.value, l);
      }
      expect([globes.length, greens.length], [2, 1]);
      expect([globes.first.disposed, globes.last.disposed, greens.single.disposed], [true, false, false]);
      expect(s.active, same(globes.last));
    });

    test('marks go to the new probe and to every probe after', () {
      s.setMarks({'MYS': PlaceStatus.been, 'JPN': PlaceStatus.unmarked});
      s.setLook(MapLook.green);
      expect(greens.single.marks, {'MYS': Status.been});
      s.setMarks({'JPN': PlaceStatus.lived});
      expect(greens.single.marks, {'JPN': Status.lived});
      expect(flat.marks, {'JPN': Status.lived});
    });

    test('taps only from the active probe', () async {
      final got = <String>[];
      final sub = s.onTap.listen(got.add);
      s.setLook(MapLook.green);
      flat.taps.add('MYS'); // hidden
      greens.single.taps.add('JPN');
      greens.single.taps.add('ZZZ'); // unknown code
      await Future<void>.delayed(Duration.zero);
      s.setLook(MapLook.flat);
      greens.single.taps.add('MYS'); // hidden now
      await Future<void>.delayed(Duration.zero);
      expect(got, ['JPN']);
      await sub.cancel();
    });

    test('errors follow the active probe', () {
      flat.err.value = 'flat broken';
      s.setLook(MapLook.green);
      expect(s.error.value, isNull);
      greens.single.err.value = 'Map failed to load.';
      expect(s.error.value, 'Map failed to load.');
      s.setLook(MapLook.flat);
      expect(s.error.value, 'flat broken');
    });

    test('same look: no notify; new look: one notify', () {
      var n = 0, lookN = 0;
      s.addListener(() => n++);
      s.look.addListener(() => lookN++);
      s.setLook(MapLook.flat);
      expect([n, lookN], [0, 0]);
      s.setLook(MapLook.green);
      expect([n, lookN], [1, 1]);
      s.setLook(MapLook.green);
      expect([n, lookN], [1, 1]);
    });

    test('dispose: all three probes', () {
      s.setLook(MapLook.green);
      s.setLook(MapLook.globe);
      s.dispose();
      disposed = true;
      expect([flat.disposed, greens.single.disposed, globes.single.disposed], [true, true, true]);
      s.setLook(MapLook.flat); // no throw after dispose
    });

    test('initialLook green: starts on the green probe, no globe', () {
      s.dispose();
      flat = FakeProbe();
      s = make(initialLook: MapLook.green);
      expect(s.look.value, MapLook.green);
      expect(s.active, same(greens.single));
      expect(globes, isEmpty);
    });
  });

  test('MapLibre pitch: green tilts to 60 (no rotate), flat stays at 0', () {
    final green = MapLibreProbe(green: '/data/green_moss_z6.v1.pmtiles');
    final plain = MapLibreProbe();
    expect(green.maxPitch, 60);
    expect([green.movements.pitch, green.movements.rotate], [true, false]);
    expect(plain.maxPitch, 0);
    expect([plain.movements.pitch, plain.movements.rotate], [false, false]);
  });

  testWidgets('credits: NASA, Mapterhorn, Copernicus, Natural Earth and the green map line', (t) async {
    await t.pumpWidget(app(const Scaffold(body: CreditsSheetView())));
    await t.pumpAndSettle();
    for (final s in [
      'NASA Earth Observatory',
      'Blue Marble Next Generation',
      'Mapterhorn',
      'Copernicus GLO-30',
      '© DLR e.V. 2010-2014',
      '© Airbus Defence and Space GmbH 2014-2018',
      'European Union and ESA',
      'Natural Earth',
      'Green map: MapLibre with NASA imagery and relief. Works offline.',
    ]) {
      expect(find.textContaining(s, findRichText: true), findsWidgets, reason: s);
    }
  });
}

/// Makes a probe and records it in [made].
FakeProbe _rec(List<FakeProbe> made) {
  final p = FakeProbe();
  made.add(p);
  return p;
}
