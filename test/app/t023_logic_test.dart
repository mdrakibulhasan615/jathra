// T-023: status fills by zoom (pure expressions) and zoom button wiring.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:summit_tracker/app/map/country_layer.dart';
import 'package:summit_tracker/app/map/map_session.dart';
import 'package:summit_tracker/app/map/map_tab.dart';
import 'package:summit_tracker/app/map/mapbox_probe.dart';
import 'package:summit_tracker/app/map/maplibre_probe.dart';
import 'package:summit_tracker/app/map/status_colors.dart';
import 'package:summit_tracker/data/data.dart';
import 'package:summit_tracker/design/design.dart';

import 'fakes.dart';
import 'helpers.dart';

const _marks = {
  'NOR': Status.been,
  'DEU': Status.unmarked,
  'MYS': Status.lived,
  'FRA': Status.wishlist,
  'AUT': Status.been,
  'BRA': Status.lived,
};

void main() {
  group('tintOpacityByZoom', () {
    test('zoom is the top-level input; codes sorted; per-status high tint', () {
      expect(tintOpacityByZoom(_marks), [
        'interpolate',
        ['linear'],
        ['zoom'],
        MapFill.zSolid,
        ['match', ['get', 'iso3'], ['AUT', 'BRA', 'FRA', 'MYS', 'NOR'], MapFill.tintLow, 0],
        MapFill.zSolid + 1,
        [
          'match',
          ['get', 'iso3'],
          ['AUT', 'NOR'],
          MapFill.tintHighBeen,
          ['BRA', 'FRA', 'MYS'],
          MapFill.tintHighPattern,
          0,
        ],
      ]);
    });

    test('no marks: constant unmarked opacity; Been only skips the empty group', () {
      expect(tintOpacityByZoom({}), ['literal', 0]);
      expect(tintOpacityByZoom({'FRA': Status.unmarked}, unmarked: 0.01), ['literal', 0.01]);
      expect(tintOpacityByZoom({'NOR': Status.been})[6], [
        'match',
        ['get', 'iso3'],
        ['NOR'],
        MapFill.tintHighBeen,
        0,
      ]);
    });
  });

  group('pattern layer', () {
    test('fill-pattern: step on zoom, small then large tiles at zLarge', () {
      expect(patternImageExpression(_marks), [
        'step',
        ['zoom'],
        ['match', ['get', 'iso3'], ['BRA', 'MYS'], 'hatch-s', ['FRA'], 'dots-s', ''],
        MapFill.zLarge,
        ['match', ['get', 'iso3'], ['BRA', 'MYS'], 'hatch-l', ['FRA'], 'dots-l', ''],
      ]);
      expect(patternImageExpression({}), ['step', ['zoom'], '', MapFill.zLarge, '']);
    });

    test('filter: Lived and Wishlist only, sorted; empty = no feature', () {
      expect(patternFilter(_marks), ['match', ['get', 'iso3'], ['BRA', 'FRA', 'MYS'], true, false]);
      expect(patternFilter({'NOR': Status.been}), ['literal', false]);
      expect(patternFilter({}), ['literal', false]);
    });

    test('opacity fades in from zSolid; zoom top level', () {
      expect(patternOpacityExpression.sublist(0, 3), ['interpolate', ['linear'], ['zoom']]);
      expect(patternOpacityExpression.sublist(3), [
        MapFill.zSolid,
        0,
        MapFill.zSolid + MapFill.patternFade,
        MapFill.pattern,
      ]);
    });

    test('image ids', () {
      expect(patternImageId(StatusKind.lived, large: false), 'hatch-s');
      expect(patternImageId(StatusKind.wishlist, large: true), 'dots-l');
    });

    test('addPatternImages: 4 images at dp x DPR, each disposed', () async {
      final got = <(String, int, double)>[];
      final images = [];
      await addPatternImages(2.5, (id, img, ratio) async {
        got.add((id, img.width, ratio));
        images.add(img);
      });
      expect(got, [
        ('hatch-s', 40, 2.5),
        ('hatch-l', 60, 2.5),
        ('dots-s', 40, 2.5),
        ('dots-l', 60, 2.5),
      ]);
      for (final img in images) {
        expect(img.debugDisposed, isTrue);
      }
    });

    test('addPatternImages: an add failure still disposes the image', () async {
      final images = [];
      await expectLater(
        addPatternImages(1, (id, img, ratio) async {
          images.add(img);
          throw StateError('add');
        }),
        throwsStateError,
      );
      expect(images.single.debugDisposed, isTrue);
    });
  });

  group('zoomBy', () {
    test('session forwards to the active probe only', () {
      final flat = FakeProbe();
      final globe = FakeProbe();
      final s = MapSession(flatFactory: () => flat, globeFactory: () => globe, knownIds: const {});
      s.zoomBy(1);
      s.toggleGlobe();
      s.zoomBy(-1);
      expect(flat.zooms, [1]);
      expect(globe.zooms, [-1]);
      s.dispose();
      s.zoomBy(1); // disposed: no-op
      expect(globe.zooms, [-1]);
    });

    test('real probes: no map yet = no-op, no throw', () {
      for (final p in [MapLibreProbe(), MapboxProbe()]) {
        p.zoomBy(1);
        p.dispose();
      }
    });

    testWidgets('map tab: zoom capsule calls the session', (t) async {
      final flat = FakeProbe();
      final db = AppDb.memory();
      final session = MapSession(flatFactory: () => flat, globeFactory: FakeProbe.new, knownIds: const {});
      addTearDown(session.dispose);
      await t.pumpWidget(host(services(db, FakeRepo()), MapTab(session: session)));
      await t.tap(find.bySemanticsLabel('Zoom in'));
      await t.tap(find.bySemanticsLabel('Zoom out'));
      await t.pump();
      expect(flat.zooms, [1, -1]);
      await closeDb(t, db);
    });
  });

  group('status dots (fix loop 2)', () {
    late final Map<String, int> classes;
    setUpAll(() {
      final data = prepareDots(
        File(countryCentersAsset).readAsStringSync(),
        prepareCountries(File(countries50mAsset).readAsStringSync(), clampForMercator: true),
      );
      classes = {
        for (final f in (jsonDecode(data)['features'] as List).cast<Map<String, Object?>>())
          (f['properties']! as Map)['iso3'] as String: (f['properties']! as Map)['dotClass'] as int,
      };
    });

    test('dotClass from the largest polygon of the real assets', () {
      expect(classes['SGP'], 2);
      expect(classes['LUX'], 1);
      expect(classes['BEL'], 0);
      expect(classes.containsKey('FRA'), isFalse); // class null: no feature
    });

    test('ringArea: unit square, either winding', () {
      expect(ringArea([[0, 0], [1, 0], [1, 1], [0, 1], [0, 0]]), 1);
      expect(ringArea([[0, 0], [0, 1], [1, 1], [1, 0], [0, 0]]), 1);
    });

    test('centre with no polygon gets class 2', () {
      const empty = '{"type":"FeatureCollection","features":[]}';
      final data = jsonDecode(prepareDots('{"XXX":[1.0,2.0,5]}', empty)) as Map;
      expect((data['features'] as List).single, {
        'type': 'Feature',
        'properties': {'iso3': 'XXX', 'dotClass': 2},
        'geometry': {
          'type': 'Point',
          'coordinates': [1.0, 2.0],
        },
      });
    });

    test('opacity: zoom top level, match on dotClass, fade per class', () {
      final e = dotOpacityExpression();
      expect(e.take(3), [
        'interpolate',
        ['linear'],
        ['zoom'],
      ]);
      expect(e.skip(3).whereType<num>(), [2.0, 3.0, 3.5, 4.5, 5.0, 6.0]);
      expect(e[4], ['match', ['get', 'dotClass'], 0, 1.0, 1, 1.0, 2, 1.0, 0]); // z2
      expect(e[6], ['match', ['get', 'dotClass'], 0, 0.0, 1, 1.0, 2, 1.0, 0]); // z3
      expect(e[14], ['match', ['get', 'dotClass'], 0, 0.0, 1, 0.0, 2, 0.0, 0]); // z6
    });

    test('filter: marked countries only; no marks = no feature', () {
      expect(dotFilter(_marks), ['match', ['get', 'iso3'], ['AUT', 'BRA', 'FRA', 'MYS', 'NOR'], true, false]);
      expect(dotFilter({}), ['literal', false]);
      expect(dotFilter({'DEU': Status.unmarked}), ['literal', false]);
    });
  });
}
