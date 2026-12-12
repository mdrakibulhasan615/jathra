import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/app/map/map_session.dart';
import 'package:summit_tracker/app/map/peak_filter.dart';
import 'package:summit_tracker/app/map/peak_filter_dropdown.dart';
import 'package:summit_tracker/app/map/peak_filter_morph.dart';
import 'package:summit_tracker/app/map/peak_layer.dart';
import 'package:summit_tracker/app/map/peak_pin_style.dart';
import 'package:summit_tracker/design/design.dart';

import '../fakes.dart';

const _all = [
  MapPeak(id: 'peak:A', name: 'A', height: 3000, rank: 1, lat: 1, lon: 2, climbed: true),
  MapPeak(id: 'peak:B', name: 'B', height: 2000, rank: 2, lat: 3, lon: 4, wishlisted: true),
  MapPeak(id: 'peak:C', name: 'C', height: 1000, rank: 3, lat: 5, lon: 6),
];

List<String> ids(List<MapPeak> l) => [for (final p in l) p.id];

void main() {
  group('TapArbiter', () {
    test('country tap fires after delay; claim cancels it; first country tap wins', () async {
      final a = TapArbiter(delay: const Duration(milliseconds: 5));
      final fired = <String>[];
      a.country(() => fired.add('A'));
      a.country(() => fired.add('B'));
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(fired, ['A']);
      a.country(() => fired.add('C'));
      a.claim();
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(fired, ['A']);
      a.claim(); // peak first, country second
      a.country(() => fired.add('D'));
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(fired, ['A']);
    });
  });
  group('PeakFilter.shows', () {
    // climbed, wishlisted -> shown, per filter
    const cases = {
      PeakFilter.all: [true, true, true, true],
      PeakFilter.climbed: [false, false, true, true],
      PeakFilter.notClimbed: [true, true, false, false],
      PeakFilter.wishlist: [false, true, false, true],
      PeakFilter.none: [false, false, false, false],
    };
    cases.forEach((f, want) {
      test(f.name, () {
        final got = [
          for (final (c, w) in [(false, false), (false, true), (true, false), (true, true)]) f.shows(climbed: c, wishlisted: w),
        ];
        expect(got, want);
      });
    });

    test('fromName: unknown or null = all', () {
      expect(PeakFilter.fromName('wishlist'), PeakFilter.wishlist);
      expect(PeakFilter.fromName('x'), PeakFilter.all);
      expect(PeakFilter.fromName(null), PeakFilter.all);
    });
  });

  group('peak data', () {
    test('peaksFor filters by state', () {
      expect(ids(peaksFor(_all, PeakFilter.climbed)), ['peak:A']);
      expect(ids(peaksFor(_all, PeakFilter.notClimbed)), ['peak:B', 'peak:C']);
      expect(ids(peaksFor(_all, PeakFilter.wishlist)), ['peak:B']);
      expect(peaksFor(_all, PeakFilter.none), isEmpty);
      expect(identical(peaksFor(_all, PeakFilter.all), _all), isTrue);
    });

    test('kind: climbed wins over wishlist', () {
      expect(_all.map((p) => p.kind), [PinKind.climbed, PinKind.wishlist, PinKind.notClimbed]);
      expect(const MapPeak(id: 'x', name: 'x', height: 1, rank: 1, lat: 0, lon: 0, climbed: true, wishlisted: true).kind, PinKind.climbed);
    });

    test('peakGeoJson: lon,lat order, id and kind', () {
      final j = jsonDecode(peakGeoJson(_all)) as Map<String, Object?>;
      final f = (j['features']! as List).first as Map<String, Object?>;
      expect((f['geometry']! as Map)['coordinates'], [2.0, 1.0]);
      expect(f['properties'], {'id': 'peak:A', 'kind': 'climbed'});
      expect((j['features']! as List).length, 3);
    });
  });

  group('MapSession pins', () {
    test('filter change sends new data to flat and a late green probe; same filter does nothing', () {
      final flat = FakeProbe(), green = FakeProbe();
      final s = MapSession(
        flatFactory: () => flat,
        globeFactory: FakeProbe.new,
        greenFactory: () => green,
        knownIds: const {},
      );
      s.setPeaks(_all);
      expect(flat.peaksJson, peakGeoJson(_all));
      s.setPeakFilter(PeakFilter.climbed);
      expect(ids(flat.peakIds), ['peak:A']);
      final sent = flat.peakSets;
      s.setPeakFilter(PeakFilter.climbed);
      expect(flat.peakSets, sent);
      s.setLook(MapLook.green);
      expect(ids(green.peakIds), ['peak:A']);
      s.dispose();
    });

    test('tap on the active probe reaches onPeakTap', () async {
      final flat = FakeProbe();
      final s = MapSession(flatFactory: () => flat, globeFactory: FakeProbe.new, knownIds: const {});
      final got = s.onPeakTap.first;
      flat.peakTaps.add('peak:A');
      expect(await got, 'peak:A');
      s.dispose();
    });
  });

  group('morph layout', () {
    const safe = Rect.fromLTRB(8, 40, 392, 600);
    const button = Rect.fromLTWH(324, 300, 52, 52);
    test('header pill reaches the button, body ends left of the button column', () {
      final (h, b) = PeakFilterMorph.layout(button, safe, 220, 248);
      expect(h, const Rect.fromLTRB(92, 300, 376, 352));
      expect(b, const Rect.fromLTRB(92, 352, 312, 600));
      expect(b.right <= button.left - 12, isTrue);
    });
    test('body stops at the safe bottom and at the left edge', () {
      final (_, b) = PeakFilterMorph.layout(const Rect.fromLTWH(324, 500, 52, 52), safe, 220, 248);
      expect(b.bottom, 600);
      final (h, _) = PeakFilterMorph.layout(const Rect.fromLTWH(100, 300, 52, 52), safe, 220, 248);
      expect(h.left, 8);
    });
  });

  group('dropdown', () {
    Widget wrap(Widget c) => MaterialApp(theme: buildTheme(), home: Scaffold(body: Center(child: c)));

    testWidgets('menu lists five choices and returns the tapped one', (t) async {
      PeakFilter? picked;
      await t.pumpWidget(wrap(PeakFilterMenu(value: PeakFilter.all, onSelect: (f) => picked = f)));
      for (final f in PeakFilter.values) {
        expect(find.text(f.label), findsOneWidget);
      }
      await t.tap(find.text('Not climbed'));
      expect(picked, PeakFilter.notClimbed);
    });

    testWidgets('share field shows the start value, opens, picks and closes', (t) async {
      PeakFilter? picked;
      await t.pumpWidget(
        wrap(PeakFilterField(value: PeakFilter.wishlist, onSelect: (f) => picked = f)),
      );
      expect(find.text('Wishlist'), findsOneWidget);
      expect(find.byType(PeakFilterMenu), findsNothing);
      await t.tap(find.text('Mountains'));
      await t.pump();
      expect(find.byType(PeakFilterMenu), findsOneWidget);
      await t.tap(find.text('None'));
      await t.pump();
      expect(picked, PeakFilter.none);
      expect(find.byType(PeakFilterMenu), findsNothing);
    });

    testWidgets('share field menu floats over content and closes on outside tap', (t) async {
      await t.pumpWidget(
        wrap(Column(children: [
          PeakFilterField(value: PeakFilter.climbed, onSelect: (_) {}),
          const SizedBox(key: Key('below'), height: 40),
        ])),
      );
      final belowTop = t.getTopLeft(find.byKey(const Key('below'))).dy;
      await t.tap(find.text('Mountains'));
      await t.pump();
      expect(t.getTopLeft(find.byKey(const Key('below'))).dy, belowTop);
      expect(find.byType(PeakFilterMenu), findsOneWidget);
      await t.tapAt(const Offset(700, 580));
      await t.pump();
      expect(find.byType(PeakFilterMenu), findsNothing);
    });
  });
}
