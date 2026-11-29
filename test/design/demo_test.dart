import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/design/design.dart';

void main() {
  for (final b in Brightness.values) {
    for (final scale in [1.0, 1.5]) {
      testWidgets('demo has no overflow: $b, 360dp, text scale $scale', (t) async {
        t.view.physicalSize = const Size(360, 800);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        await t.pumpWidget(MaterialApp(
          theme: buildTheme(b),
          home: MediaQuery(
            data: MediaQueryData(size: const Size(360, 800), textScaler: TextScaler.linear(scale)),
            child: const DesignDemoScreen(),
          ),
        ));
        // Scroll to the end so every section is laid out.
        await t.drag(find.byType(SingleChildScrollView), const Offset(0, -3000));
        await t.pump();
        expect(t.takeException(), isNull);
        expect(find.text('Mark a country', skipOffstage: false), findsOneWidget);
      });
    }
  }
}
