// T-024 item 7: the "Map style" sheet (radio rows, preparing and error states, close rules).
import 'dart:ui' show Tristate;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/app/map/map_session.dart';
import 'package:summit_tracker/app/map/map_style_sheet.dart';
import 'package:summit_tracker/design/design.dart' show GlassSheet, Ph;

import '../helpers.dart';

const _simple = 'Simple, Dark flat map. Works offline.';
const _globe = 'Globe, 3D globe. Needs the internet.';
const _green = 'Green, Terrain colours and relief. Works offline. Tilt with two fingers.';

void main() {
  Future<List<MapLook>> pumpSheet(WidgetTester t, GreenPrep prep, {double scale = 1}) async {
    final got = <MapLook>[];
    await t.pumpWidget(
      app(
        Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: MapStyleList(look: MapLook.flat, prep: prep, onSelect: got.add),
          ),
        ),
        scale: scale,
      ),
    );
    return got;
  }

  testWidgets('idle: three radio rows, Simple checked, a tap selects', (t) async {
    small(t);
    final h = t.ensureSemantics();
    final got = await pumpSheet(t, GreenPrep.idle);
    expect(
      t.getSemantics(find.bySemanticsLabel(_simple)),
      isSemantics(isInMutuallyExclusiveGroup: true, hasCheckedState: true, isChecked: true, isButton: true, hasTapAction: true, isEnabled: true, hasEnabledState: true),
    );
    expect(
      t.getSemantics(find.bySemanticsLabel(_green)),
      isSemantics(isInMutuallyExclusiveGroup: true, hasCheckedState: true, isChecked: false, isButton: true, hasTapAction: true, isEnabled: true, hasEnabledState: true),
    );
    await t.tap(find.bySemanticsLabel(_globe));
    await t.tap(find.bySemanticsLabel(_green));
    expect(got, [MapLook.globe, MapLook.green]);
    await expectTargets(t);
    h.dispose();
  });

  testWidgets('preparing: Simple and Globe off, Green says so, hourglass with reduce motion', (t) async {
    small(t); // reduce motion on
    final h = t.ensureSemantics();
    final got = await pumpSheet(t, GreenPrep.preparing);
    expect(find.text(MapStyleList.preparingText), findsOneWidget);
    expect(find.byIcon(Ph.hourglass), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    final simple = t.getSemantics(find.bySemanticsLabel(_simple));
    expect(simple.flagsCollection.isEnabled, Tristate.isFalse);
    final green = t.getSemantics(find.bySemanticsLabel('Green, ${MapStyleList.preparingText}'));
    expect(green.flagsCollection.isLiveRegion, isTrue);
    await t.tap(find.text('Simple'), warnIfMissed: false);
    await t.tap(find.text('Globe'), warnIfMissed: false);
    expect(got, isEmpty);
    h.dispose();
  });

  testWidgets('preparing with motion: a spinner', (t) async {
    await pumpSheet(t, GreenPrep.preparing);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('failed: error text and icon; a Green tap retries', (t) async {
    small(t);
    final got = await pumpSheet(t, GreenPrep.failed);
    expect(find.text(MapStyleList.failedText), findsOneWidget);
    expect(find.byIcon(Ph.warningCircle), findsOneWidget);
    await t.tap(find.text('Green'));
    expect(got, [MapLook.green]);
  });

  testWidgets('200% text: no overflow', (t) async {
    small(t);
    await pumpSheet(t, GreenPrep.failed, scale: 2);
    expect(t.takeException(), isNull);
  });

  testWidgets('showMapStyleSheet: true closes, false stays; no X; map tap and drag close (T-030)', (t) async {
    small(t);
    final look = ValueNotifier(MapLook.flat);
    final prep = ValueNotifier(GreenPrep.idle);
    var close = false;
    final asked = <MapLook>[];
    await t.pumpWidget(
      app(
        Builder(
          builder: (c) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => showMapStyleSheet(
                  c,
                  look: look,
                  prep: prep,
                  onSelect: (l) async {
                    asked.add(l);
                    return close;
                  },
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    await t.tap(find.text('Green'));
    await t.pumpAndSettle();
    expect(find.text('Map style'), findsOneWidget, reason: 'false keeps the sheet open');
    prep.value = GreenPrep.failed; // the sheet follows the state
    await t.pump();
    expect(find.text(MapStyleList.failedText), findsOneWidget);
    close = true;
    await t.tap(find.text('Globe'));
    await t.pumpAndSettle();
    expect(find.text('Map style'), findsNothing);
    expect(asked, [MapLook.green, MapLook.globe]);
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    expect(find.byType(GlassSheet), findsOneWidget);
    expect(find.bySemanticsLabel('Close'), findsNothing);
    await t.tapAt(const Offset(10, 10)); // map above the sheet
    await t.pumpAndSettle();
    expect(find.text('Map style'), findsNothing);
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    await t.fling(find.text('Map style'), const Offset(0, 60), 1500);
    await t.pumpAndSettle();
    expect(find.text('Map style'), findsNothing);
  });
}
