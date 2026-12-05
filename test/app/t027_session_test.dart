// T-027 (tests first, part 2): MapSession status filter, the legend chips, map vs share independence.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/app/map/map_session.dart';
import 'package:summit_tracker/app/map/map_tab_view.dart';
import 'package:summit_tracker/app/map/status_colors.dart';
import 'package:summit_tracker/app/share/share_flow.dart';
import 'package:summit_tracker/app/share/share_page.dart';
import 'package:summit_tracker/data/data.dart';
import 'package:summit_tracker/design/design.dart';

import '../data/data_helpers.dart';
import 'fakes.dart';
import 'helpers.dart';

const _marks = {'MYS': PlaceStatus.been, 'JPN': PlaceStatus.lived, 'FRA': PlaceStatus.wishlist};
const _all = {'MYS': Status.been, 'JPN': Status.lived, 'FRA': Status.wishlist};
const _noBeen = {'JPN': Status.lived, 'FRA': Status.wishlist};

const _shapes = '{"v":1,"scale":10,"shapes":{'
    '"u000":[[0,0,100,0,100,100]],"u001":[[200,0,300,0,300,100]],"u002":[[400,0,500,0,500,100]]}}';

void main() {
  group('MapSession filter', () {
    late FakeProbe flat, globe, green;
    late MapSession s;

    MapSession make() => MapSession(
      flatFactory: () => flat,
      globeFactory: () => globe,
      greenFactory: () => green,
      knownIds: {'MYS', 'JPN', 'FRA'},
    );

    setUp(() {
      flat = FakeProbe();
      globe = FakeProbe();
      green = FakeProbe();
      s = make();
    });

    tearDown(() {
      try {
        s.dispose();
      } on FlutterError catch (_) {} // already disposed in a test
    });

    test('shown starts with all three statuses', () {
      expect(s.shown.value, {Status.been, Status.lived, Status.wishlist});
    });

    test('toggle pushes the filtered marks to flat, globe and green', () {
      s.setLook(MapLook.green);
      s.setLook(MapLook.globe); // last: leaving the globe disposes it (T-014)
      s.setMarks(_marks);
      expect(flat.marks, _all);
      s.toggleStatus(Status.been);
      expect(s.shown.value, {Status.lived, Status.wishlist});
      for (final p in [flat, globe, green]) {
        expect(p.marks, _noBeen);
      }
    });

    test('a probe made after the toggle gets the filtered marks', () {
      s.setMarks(_marks);
      s.toggleStatus(Status.been);
      s.setLook(MapLook.globe);
      expect(globe.marks, _noBeen);
      s.setLook(MapLook.green);
      expect(green.marks, _noBeen);
    });

    test('setMarks while filtered keeps the filter', () {
      s.toggleStatus(Status.wishlist);
      s.setMarks(_marks);
      expect(flat.marks, {'MYS': Status.been, 'JPN': Status.lived});
    });

    test('second toggle restores the status', () {
      s.setMarks(_marks);
      s.toggleStatus(Status.been);
      s.toggleStatus(Status.been);
      expect(s.shown.value, Status.values.where((x) => x != Status.unmarked).toSet());
      expect(flat.marks, _all);
    });

    test('setShown sets the filter; all hidden gives the plain map', () {
      s.setMarks(_marks);
      s.setShown(const {});
      expect(flat.marks, isEmpty);
      s.setShown({Status.lived});
      expect(flat.marks, {'JPN': Status.lived});
    });

    test('a tap on a hidden country is still emitted', () async {
      s.setMarks(_marks);
      s.toggleStatus(Status.been);
      final got = <String>[];
      final sub = s.onTap.listen(got.add);
      flat.taps.add('MYS');
      await Future<void>.delayed(Duration.zero);
      expect(got, ['MYS']);
      await sub.cancel();
    });

    test('same value does not notify', () {
      var n = 0;
      s.shown.addListener(() => n++);
      s.setShown({Status.been, Status.lived, Status.wishlist});
      expect(n, 0);
      s.toggleStatus(Status.lived);
      expect(n, 1);
      s.setShown({Status.been, Status.wishlist});
      expect(n, 1);
    });

    test('no-op after dispose', () {
      s.setMarks(_marks);
      s.dispose();
      expect(() => s.toggleStatus(Status.been), returnsNormally);
      expect(() => s.setShown(const {}), returnsNormally);
      expect(flat.marks, _all);
    });
  });

  group('legend chips', () {
    setUpAll(loadAppFont);

    Widget legend(Set<Status> shown, void Function(Status) onToggle, {double scale = 1}) => app(
      Scaffold(body: Align(alignment: Alignment.topLeft, child: MapLegend(shown: shown, onToggle: onToggle))),
      scale: scale,
    );

    testWidgets('a tap on a chip calls onToggle with its status', (t) async {
      small(t);
      final got = <Status>[];
      await t.pumpWidget(legend(Status.values.toSet(), got.add));
      await t.tap(find.text('Been'));
      await t.tap(find.text('Wishlist'));
      expect(got, [Status.been, Status.wishlist]);
    });

    testWidgets('hidden chip uses ink3 (>= 4.5:1); shown chip uses ink2', (t) async {
      small(t);
      await t.pumpWidget(legend({Status.lived, Status.wishlist}, (_) {}));
      expect(t.widget<Text>(find.text('Been')).style?.color, Palette.ink3);
      expect(t.widget<Text>(find.text('Lived')).style?.color, Palette.ink2);
    });

    testWidgets('semantics: button, toggled, "Been, hidden" / "Lived, shown"', (t) async {
      small(t);
      final h = t.ensureSemantics();
      await t.pumpWidget(legend({Status.lived, Status.wishlist}, (_) {}));
      expect(
        t.getSemantics(find.bySemanticsLabel('Been, hidden')),
        matchesSemantics(label: 'Been, hidden', isButton: true, hasToggledState: true, isToggled: false,
            hasTapAction: true, hasFocusAction: true, isEnabled: true, hasEnabledState: true, isFocusable: true),
      );
      expect(
        t.getSemantics(find.bySemanticsLabel('Lived, shown')),
        matchesSemantics(label: 'Lived, shown', isButton: true, hasToggledState: true, isToggled: true,
            hasTapAction: true, hasFocusAction: true, isEnabled: true, hasEnabledState: true, isFocusable: true),
      );
      h.dispose();
    });

    for (final scale in [1.0, 2.0]) {
      testWidgets('each chip is at least 48 x 48 at text scale $scale', (t) async {
        small(t);
        final h = t.ensureSemantics();
        await t.pumpWidget(legend({Status.been}, (_) {}, scale: scale));
        for (final l in ['Been, shown', 'Lived, hidden', 'Wishlist, hidden']) {
          final r = t.getRect(find.bySemanticsLabel(l));
          expect(r.width, greaterThanOrEqualTo(48), reason: l);
          expect(r.height, greaterThanOrEqualTo(48), reason: l);
        }
        h.dispose();
        await expectTargets(t);
        expect(t.takeException(), isNull);
      });
    }
  });

  group('map and share filters are independent', () {
    setUpAll(loadAppFont);

    testWidgets('a map toggle does not change share; a share toggle does not change the map', (t) async {
      final s = MapSession(
        flatFactory: FakeProbe.new,
        globeFactory: FakeProbe.new,
        knownIds: {'u000', 'u001', 'u002'},
      );
      s.toggleStatus(Status.lived);
      final db = (await t.runAsync(() async {
        final db = await memDb(countries: fullFixture());
        final repo = DriftPlacesRepository(db);
        await repo.setStatus('u000', PlaceStatus.been);
        await repo.setStatus('u001', PlaceStatus.lived);
        return db;
      }))!;
      await t.pumpWidget(
        host(services(db, DriftPlacesRepository(db)), SharePage(loadShapes: () async => _shapes, share: (_) async {})),
      );
      final f = find.byType(ShareView);
      for (var i = 0; i < 50 && f.evaluate().isEmpty; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await t.pump();
      }
      // Map has Lived hidden; share still starts at Been + Lived.
      expect(t.widget<ShareView>(f).shown, {Status.been, Status.lived});
      t.widget<ShareView>(f).onToggle(Status.been);
      await t.pump();
      expect(t.widget<ShareView>(f).shown, {Status.lived});
      expect(s.shown.value, {Status.been, Status.wishlist});
      s.dispose();
      await t.pumpWidget(const SizedBox());
      await closeDb(t, db);
    });
  });
}
