// T-024 fix loop 1: MapTab._selectLook through the Map style sheet, with a fake prepareGreen.
import 'package:flutter_test/flutter_test.dart';
import 'package:summit_tracker/app/map/map_session.dart';
import 'package:summit_tracker/app/map/map_style_sheet.dart';
import 'package:summit_tracker/app/map/map_tab.dart';
import 'package:summit_tracker/app/settings/settings_service.dart';
import 'package:summit_tracker/data/data.dart';
import 'package:summit_tracker/design/design.dart' show Motion;

import 'fakes.dart';
import 'helpers.dart';

/// Fake copy step: each call runs the next entry (throw or complete).
class _Prep {
  _Prep(this.fails);
  final List<bool> fails;
  int calls = 0;
  Future<void> call() async {
    final fail = fails[calls++];
    if (fail) throw StateError('copy failed');
  }
}

void main() {
  late AppDb db;
  late MapSession session;

  Future<void> pump(WidgetTester t, Future<void> Function() prepare) async {
    small(t); // reduce motion: no sheet animation, no spinner
    db = AppDb.memory();
    session = MapSession(
      flatFactory: FakeProbe.new,
      globeFactory: FakeProbe.new,
      greenFactory: FakeProbe.new,
      knownIds: const {},
    );
    addTearDown(session.dispose);
    await t.pumpWidget(host(services(db, FakeRepo()), MapTab(session: session, prepareGreen: prepare)));
    await settle(t);
  }

  Future<void> openSheet(WidgetTester t) async {
    await t.tap(find.bySemanticsLabel(RegExp('^Map style, ')));
    await settle(t);
    expect(find.text('Map style'), findsOneWidget);
  }

  Future<void> pick(WidgetTester t, String title) async {
    await t.tap(find.text(title));
    await settle(t);
    await t.pump();
    await t.pump(Motion.exit); // T-030 sheet: the 200 ms slide out ends
  }

  Finder sheet() => find.text('Map style');
  Future<String?> saved() => meta(db, 'map_look');

  testWidgets('success: copy, switch to green, save, close', (t) async {
    final prep = _Prep([false]);
    await pump(t, prep.call);
    await openSheet(t);
    await pick(t, 'Green');
    expect(prep.calls, 1);
    expect(session.look.value, MapLook.green);
    expect(session.greenProbe, isNotNull);
    expect(sheet(), findsNothing);
    expect(await t.runAsync(saved), 'green');
    expect(await t.runAsync(() => SettingsService(db).mapLook), MapLook.green);
    await closeDb(t, db);
  });

  testWidgets('preparing: sheet stays and shows the state until the copy ends', (t) async {
    var release = false;
    await pump(t, () async {
      while (!release) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
    });
    await openSheet(t);
    await pick(t, 'Green');
    expect(find.text(MapStyleList.preparingText), findsOneWidget);
    expect(session.look.value, MapLook.flat);
    expect(sheet(), findsOneWidget);
    release = true;
    await settle(t);
    await t.pump();
    await t.pump(Motion.exit);
    expect(session.look.value, MapLook.green);
    expect(sheet(), findsNothing);
    await closeDb(t, db);
  });

  testWidgets('throw: failed state, no switch, no save, sheet stays', (t) async {
    final prep = _Prep([true]);
    await pump(t, prep.call);
    await openSheet(t);
    await pick(t, 'Green');
    expect(prep.calls, 1);
    expect(find.text(MapStyleList.failedText), findsOneWidget);
    expect(session.look.value, MapLook.flat);
    expect(session.greenProbe, isNull);
    expect(sheet(), findsOneWidget);
    expect(await t.runAsync(saved), isNull);
    await closeDb(t, db);
  });

  testWidgets('retry after a throw: second tap copies again and switches', (t) async {
    final prep = _Prep([true, false]);
    await pump(t, prep.call);
    await openSheet(t);
    await pick(t, 'Green');
    expect(find.text(MapStyleList.failedText), findsOneWidget);
    await pick(t, 'Green');
    expect(prep.calls, 2);
    expect(session.look.value, MapLook.green);
    expect(sheet(), findsNothing);
    expect(await t.runAsync(saved), 'green');
    await closeDb(t, db);
  });

  testWidgets('same look: sheet closes only, no save, no copy', (t) async {
    final prep = _Prep([]);
    await pump(t, prep.call);
    await openSheet(t);
    await pick(t, 'Simple');
    expect(sheet(), findsNothing);
    expect(session.look.value, MapLook.flat);
    expect(prep.calls, 0);
    expect(await t.runAsync(saved), isNull);
    await closeDb(t, db);
  });

  testWidgets('green probe exists: a second green open does not copy again', (t) async {
    final prep = _Prep([false]);
    await pump(t, prep.call);
    await openSheet(t);
    await pick(t, 'Green');
    await openSheet(t);
    await pick(t, 'Simple');
    expect(await t.runAsync(saved), 'flat');
    await openSheet(t);
    await pick(t, 'Green');
    expect(prep.calls, 1);
    expect(session.look.value, MapLook.green);
    await closeDb(t, db);
  });

  testWidgets('after a failed copy, picking Simple resets the failed state', (t) async {
    final prep = _Prep([true]);
    await pump(t, prep.call);
    await openSheet(t);
    await pick(t, 'Green');
    expect(find.text(MapStyleList.failedText), findsOneWidget);
    await pick(t, 'Simple');
    expect(sheet(), findsNothing);
    await openSheet(t);
    expect(find.text(MapStyleList.failedText), findsNothing);
    expect(find.text('Terrain colours and relief. Works offline. Tilt with two fingers.'), findsOneWidget);
    await closeDb(t, db);
  });
}
