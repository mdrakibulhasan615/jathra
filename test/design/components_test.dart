import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/design/design.dart';

Widget wrap(Widget child) => MaterialApp(
      theme: buildTheme(),
      home: Scaffold(body: Center(child: child)),
    );

void main() {
  testWidgets('AppButton: height >= 48, tap works, disabled and loading ignore taps', (t) async {
    var n = 0;
    await t.pumpWidget(wrap(AppButton(label: 'Save', onPressed: () => n++)));
    expect(t.getSize(find.byType(AppButton)).height, greaterThanOrEqualTo(52));
    await t.tap(find.text('Save'));
    expect(n, 1);

    await t.pumpWidget(wrap(const AppButton(label: 'Save', onPressed: null)));
    await t.tap(find.text('Save'), warnIfMissed: false);
    expect(n, 1);

    await t.pumpWidget(wrap(AppButton(label: 'Save', loading: true, onPressed: () => n++)));
    await t.tap(find.byType(AppButton), warnIfMissed: false);
    expect(n, 1);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('AppButton keeps width while loading', (t) async {
    await t.pumpWidget(wrap(AppButton(label: 'Save country', onPressed: () {})));
    final w = t.getSize(find.byType(AppButton)).width;
    await t.pumpWidget(wrap(AppButton(label: 'Save country', loading: true, onPressed: () {})));
    expect(t.getSize(find.byType(AppButton)).width, w);
  });

  testWidgets('AppTextField: label above, error text shown, min height 56', (t) async {
    await t.pumpWidget(wrap(const AppTextField(
      label: 'Email',
      requiredMark: '(required)',
      errorText: 'Bad email',
    )));
    expect(find.text('Email (required)'), findsOneWidget);
    expect(find.text('Bad email'), findsOneWidget);
    expect(find.byIcon(Ph.warningCircle), findsOneWidget);
    expect(t.getSize(find.byType(TextField)).height, greaterThanOrEqualTo(56));
  });

  testWidgets('AppTextField: semantics label includes the required mark', (t) async {
    await t.pumpWidget(wrap(const AppTextField(label: 'Email', requiredMark: '(required)')));
    expect(find.bySemanticsLabel(RegExp(r'Email \(required\)')), findsWidgets);
  });

  testWidgets('AppScaffold: back button has a default tooltip', (t) async {
    await t.pumpWidget(MaterialApp(
      theme: buildTheme(),
      home: Builder(
        builder: (c) => TextButton(
          onPressed: () => Navigator.push(c,
              MaterialPageRoute<void>(builder: (_) => const AppScaffold(title: 'T', body: SizedBox()))),
          child: const Text('go'),
        ),
      ),
    ));
    await t.tap(find.text('go'));
    await t.pumpAndSettle();
    expect(find.byTooltip('Back'), findsOneWidget);
  });

  testWidgets('AppScaffold: no Back on the first route after a rebuild under a sheet', (t) async {
    final tick = ValueNotifier(0);
    addTearDown(tick.dispose);
    await t.pumpWidget(MaterialApp(
      theme: buildTheme(),
      home: ValueListenableBuilder<int>(
        valueListenable: tick,
        builder: (c, n, _) => AppScaffold(
          title: 'Tab $n',
          body: TextButton(
            onPressed: () => showModalBottomSheet<void>(context: c, builder: (_) => const Text('sheet')),
            child: const Text('open'),
          ),
        ),
      ),
    ));
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    tick.value++; // a mark change rebuilds the tab while the sheet is on top
    await t.pump();
    expect(find.byTooltip('Back'), findsNothing);
    Navigator.pop(t.element(find.text('sheet')));
    await t.pumpAndSettle();
    expect(find.text('Tab 1'), findsOneWidget);
    expect(find.byTooltip('Back'), findsNothing);
  });

  testWidgets('AppTextField: helper text and typing', (t) async {
    String? v;
    await t.pumpWidget(wrap(AppTextField(label: 'Country', helperText: 'Help', onChanged: (s) => v = s)));
    expect(find.text('Help'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'Chile');
    expect(v, 'Chile');
  });

  testWidgets('AppScaffold: title and body', (t) async {
    await t.pumpWidget(MaterialApp(
      theme: buildTheme(),
      home: const AppScaffold(title: 'Hi', body: Text('Body')),
    ));
    expect(find.text('Hi'), findsOneWidget);
    expect(find.text('Body'), findsOneWidget);
  });
}
