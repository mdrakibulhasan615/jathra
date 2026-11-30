import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:summit_tracker/m0/route3d/route_data.dart';

void main() {
  group('greatCircle', () {
    test('end points equal the inputs and length is n', () {
      final p = greatCircle(101.7, 2.75, 116.05, 5.94, n: 20);
      expect(p, hasLength(20));
      expect(p.first, [101.7, 2.75]);
      expect(p.last, [116.05, 5.94]);
      // A great-circle arc between two north points bulges north of the chord.
      expect(p[10][1], greaterThan((2.75 + 5.94) / 2));
    });

    test('default n is 64', () {
      expect(greatCircle(0, 0, 10, 10), hasLength(64));
    });

    test('same point gives n copies', () {
      final p = greatCircle(116.5, 6.0, 116.5, 6.0, n: 5);
      expect(p, List.filled(5, [116.5, 6.0]));
    });

    test('antimeridian: longitudes go the short way, past 180', () {
      final p = greatCircle(170, 10, -170, 10, n: 11);
      for (var i = 1; i < p.length; i++) {
        expect((p[i][0] - p[i - 1][0]).abs(), lessThan(5));
      }
      expect(p.last[0], closeTo(190, 1e-9)); // -170 + 360
      expect(p.last[1], 10);
      expect(p[5][0], closeTo(180, 1e-6));
    });

    test('bad n and antipodal points throw ArgumentError', () {
      expect(() => greatCircle(0, 0, 1, 1, n: 1), throwsArgumentError);
      expect(() => greatCircle(0, 0, 180, 0), throwsArgumentError);
    });
  });

  test('bearing points north and east', () {
    expect(bearing(0, 0, 0, 1), closeTo(0, 1e-9));
    expect(bearing(0, 0, 1, 0), closeTo(90, 1e-9));
    expect(bearing(0, 0, -1, 0), closeTo(270, 1e-9));
  });

  group('parseRoutes', () {
    final asset = File('assets/m0/routes_demo.json').readAsStringSync();

    test('parses the demo asset', () {
      final set = parseRoutes(asset);
      expect(set.routes.map((r) => r.id), ['demo-a', 'demo-b']);
      final a = set.routes.first;
      expect(a.legs.map((l) => l.kind), [LegKind.flight, LegKind.hike]);
      expect(a.legs.first.coords, [
        [101.7, 2.75],
        [116.05, 5.94],
      ]);
      expect(a.legs[1].coords.length, inInclusiveRange(6, 8));
      expect(a.legs[1].coords.every((c) => c.length == 3), isTrue);
      expect(set.routes[1].legs.single.coords.length, inInclusiveRange(6, 8));
    });

    test('asset: every name has "demo" and coordinates are in range', () {
      final set = parseRoutes(asset);
      for (final r in set.routes) {
        expect(r.title.toLowerCase(), contains('demo'));
        expect(r.stops, isNotEmpty);
        for (final s in r.stops) {
          expect(s.name, contains('demo'));
        }
        for (final c in r.legs.expand((l) => l.coords)) {
          expect(c[0], inInclusiveRange(-180, 180));
          expect(c[1], inInclusiveRange(-90, 90));
          if (c.length == 3) expect(c[2], inInclusiveRange(0, 9000));
        }
      }
    });

    test('bad or empty input throws RouteDataException', () {
      for (final bad in [
        '',
        '   ',
        '{not json',
        '[]',
        '{}',
        '{"routes":[]}',
        '{"routes":[{"id":"x","title":"t","legs":[]}]}',
        '{"routes":[{"id":"x","title":"t","legs":[{"kind":"boat","coords":[[0,0],[1,1]]}]}]}',
        '{"routes":[{"id":"x","title":"t","legs":[{"kind":"hike","coords":[[0,0]]}]}]}',
        '{"routes":[{"id":"x","title":"t","legs":[{"kind":"hike","coords":[[0,0],[200,1]]}]}]}',
        '{"routes":[{"id":"x","title":"t","legs":[{"kind":"hike","coords":[[0,0],["a",1]]}]}]}',
        '{"routes":[{"id":"x","title":"t","legs":[{"kind":"hike","coords":[[0,0],[1,1]]}],"stops":[{"name":"s","lon":0}]}]}',
      ]) {
        expect(
          () => parseRoutes(bad),
          throwsA(isA<RouteDataException>()),
          reason: bad,
        );
      }
    });

    test('repeated route id throws RouteDataException', () {
      const r =
          '{"id":"x","title":"t","legs":[{"kind":"hike","coords":[[0,0],[1,1]]}]}';
      expect(
        () => parseRoutes('{"routes":[$r,$r]}'),
        throwsA(isA<RouteDataException>()),
      );
    });
  });

  test('routeGeoJson: flight arc, hike line, stop points', () {
    final a = parseRoutes(File('assets/m0/routes_demo.json').readAsStringSync())
        .routes
        .first;
    final fc = jsonDecode(routeGeoJson(a)) as Map<String, Object?>;
    final f = (fc['features'] as List).cast<Map<String, Object?>>();
    final kinds = [for (final x in f) (x['properties'] as Map)['kind']];
    expect(kinds, ['flight', 'hike', 'stop', 'stop', 'stop', 'stop']);
    final flight = (f[0]['geometry'] as Map)['coordinates'] as List;
    expect(flight, hasLength(64));
    expect(flight.first, [101.7, 2.75]);
    expect(flight.last, [116.05, 5.94]);
    final hike = (f[1]['geometry'] as Map)['coordinates'] as List;
    expect(hike, a.legs[1].coords);
  });

  group('replay', () {
    test('clampReplayZoom keeps the zoom in 11..14.5', () {
      expect(clampReplayZoom(3), 11);
      expect(clampReplayZoom(12.5), 12.5);
      expect(clampReplayZoom(18), 14.5);
    });

    test('step time is 2 s', () => expect(replayStepMs, 2000));

    test('replaySteps: no repeat, bearing to the next, last is null', () {
      const r = TripRoute('x', 't', [
        Leg(LegKind.flight, [
          [0, 0],
          [1, 0],
        ]),
        Leg(LegKind.hike, [
          [1, 0, 10],
          [1, 1, 20],
          [1, 1, 20],
        ]),
      ], []);
      final s = replaySteps(r, hikeZoom: 20, flightZoom: 2);
      expect(s.map((e) => (e.lon, e.lat)), [(0, 0), (1, 0), (1, 1)]);
      expect(s.map((e) => e.zoom), [11, 11, 14.5]);
      expect(s[0].bearing, closeTo(90, 1e-9));
      expect(s[1].bearing, closeTo(0, 1e-9));
      expect(s.last.bearing, isNull);
    });

    test('demo asset steps stay in the zoom limits', () {
      final set = parseRoutes(
        File('assets/m0/routes_demo.json').readAsStringSync(),
      );
      for (final r in set.routes) {
        final s = replaySteps(r);
        expect(s, isNotEmpty);
        for (final x in s) {
          expect(x.zoom, inInclusiveRange(replayMinZoom, replayMaxZoom));
        }
      }
    });
  });
}
