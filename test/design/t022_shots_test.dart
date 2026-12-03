// T-022 off-device component screenshots (frosted fallback: flutter test has no shader filters).
// Run: flutter test test/design/t022_shots_test.dart --dart-define=SHOTS=true
// Output: .shots/t22_*.png
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/design/design.dart';

import '../app/helpers.dart' show loadAppFont;

const _shots = bool.fromEnvironment('SHOTS');
final _key = GlobalKey();

/// A dark map stand-in: water, land blocks and three marked countries, so the glass has a backdrop.
class _FakeMap extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    c.drawRect(Offset.zero & s, Paint()..color = Palette.mapWater);
    final land = Paint()..color = Palette.mapLand;
    for (var i = 0; i < 14; i++) {
      final x = (i * 97 % 360).toDouble(), y = (i * 173 % 900).toDouble();
      c.drawRRect(RRect.fromLTRBR(x, y, x + 140, y + 110, const Radius.circular(30)), land);
    }
    final marks = [Palette.been, Palette.lived, Palette.wishlist];
    for (var i = 0; i < 3; i++) {
      c.drawCircle(Offset(80.0 + i * 120, 260.0 + i * 180), 46, Paint()..color = marks[i].withValues(alpha: 0.55));
    }
  }

  @override
  bool shouldRepaint(_FakeMap old) => false;
}

Future<void> _shot(WidgetTester t, String name, Widget body, {double scale = 1, bool small = false}) async {
  t.view.devicePixelRatio = small ? 2 : 2.6;
  t.view.physicalSize = small ? const Size(720, 1280) : const Size(1071.2, 2379);
  addTearDown(t.view.reset);
  await t.pumpWidget(RepaintBoundary(
    key: _key,
    child: MaterialApp(
      theme: buildTheme(),
      home: Builder(
        builder: (c) => MediaQuery(
          data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale), disableAnimations: true), // static spinner
          child: Scaffold(
            body: BackdropGroup(
              child: Stack(children: [
                Positioned.fill(child: CustomPaint(painter: _FakeMap())),
                Positioned.fill(child: SafeArea(child: SingleChildScrollView(padding: const EdgeInsets.all(Gap.edge), child: body))),
              ]),
            ),
          ),
        ),
      ),
    ),
  ));
  await t.pumpAndSettle();
  expect(t.takeException(), isNull);
  final b = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await b.toImage(pixelRatio: t.view.devicePixelRatio);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('.shots/t22_$name.png')
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  });
}

Widget _controls() => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GlassCard(
          onOpen: () {},
          openLabel: 'Open stats',
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const NumeralBlock(label: 'Countries visited', head: '12', tail: ' of 197', caption: '6.1% of the world'),
            const SizedBox(height: Gap.x3),
            Wrap(spacing: Gap.x2, children: [
              PillChip(label: 'Been', icon: Ph.checkCircle, iconColor: Palette.been, count: '9', selected: true, compact: true, onTap: () {}),
              PillChip(label: 'Lived', icon: Ph.house, iconColor: Palette.lived, count: '2', selected: false, compact: true, onTap: () {}),
              PillChip(label: 'Wishlist', icon: Ph.star, iconColor: Palette.wishlist, count: '14', selected: false, compact: true, onTap: () {}),
            ]),
          ]),
        ),
        const SizedBox(height: Gap.x3),
        Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          const TripMarker(heading: 0.6),
          const Spacer(),
          Column(children: [
            RoundMapButton(icon: Ph.magnifyingGlass, label: 'Search countries', onTap: () {}),
            const SizedBox(height: Gap.x3),
            RoundMapButton(icon: Ph.stack, label: 'Map style', onTap: () {}, active: true),
            const SizedBox(height: Gap.x3),
            ZoomCapsule(onIn: () {}, onOut: () {}),
          ]),
        ]),
        const SizedBox(height: Gap.x3),
        GlassBanner(title: 'Location is off', body: 'Turn it on to see where you are.', action: 'Open settings', onAction: () {}, onClose: () {}),
        const SizedBox(height: Gap.x6),
        Center(child: BottomPill(index: 1, onChanged: (_) {})),
      ],
    );

Widget _surfaces() => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GlassSheet(
          title: 'Malaysia',
          onClose: () {},
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            ListRow(title: 'Been', subtitle: 'Since 2019', icon: Ph.checkCircle, iconColor: Palette.been, onTap: () {}),
            ListRow(title: 'Include territories', trailing: GlassToggle(value: true, label: 'Include territories', onChanged: (_) {})),
            const Padding(padding: EdgeInsets.symmetric(vertical: Gap.x2), child: StatusDot(online: true)),
            AppButton(label: 'Save', fullWidth: true, onPressed: () {}),
          ]),
        ),
        const SizedBox(height: Gap.x3),
        GlassDialog(title: 'Delete all data?', body: 'This deletes 23 places and 38 trips from this phone. You cannot undo this.', actions: [
          AppButton(label: 'Delete all', icon: Ph.trash, variant: AppButtonVariant.destructive, fullWidth: true, onPressed: () {}),
          AppButton(label: 'Cancel', variant: AppButtonVariant.secondary, fullWidth: true, onPressed: () {}),
        ]),
        const SizedBox(height: Gap.x3),
        Wrap(spacing: Gap.x2, runSpacing: Gap.x2, children: [
          const AppButton(label: 'Disabled', onPressed: null),
          AppButton(label: 'Saving', loading: true, onPressed: () {}),
        ]),
      ],
    );

void main() {
  setUpAll(() async {
    if (!_shots) return;
    await loadAppFont();
    WidgetsApp.debugAllowBannerOverride = false;
  });

  testWidgets('controls', (t) => _shot(t, 'controls', _controls()), skip: !_shots);
  testWidgets('surfaces', (t) => _shot(t, 'surfaces', _surfaces()), skip: !_shots);
  testWidgets('controls at 200% text, 360 dp', (t) => _shot(t, 'controls_200', _controls(), scale: 2, small: true), skip: !_shots);
  testWidgets('surfaces at 200% text, 360 dp', (t) => _shot(t, 'surfaces_200', _surfaces(), scale: 2, small: true), skip: !_shots);
}
