import 'dart:io';

import 'package:flutter/services.dart' show ByteData, FontLoader;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/app/bootstrap_error_view.dart';
import 'package:summit_tracker/app/map/country_sheet.dart';
import 'package:summit_tracker/app/map/country_sheet_rules.dart';
import 'package:summit_tracker/app/map/map_tab_view.dart';
import 'package:summit_tracker/app/shell.dart';
import 'package:summit_tracker/data/place_status.dart';
import 'package:summit_tracker/design/components/app_button.dart';
import 'package:summit_tracker/design/theme.dart';

Widget app(Widget home, {double scale = 1}) => MaterialApp(
  theme: buildTheme(Brightness.light),
  builder: (c, w) => MediaQuery(
    data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)),
    child: w!,
  ),
  home: home,
);

void small(WidgetTester t) {
  t.view.physicalSize = const Size(360, 640);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

class Counter extends StatefulWidget {
  const Counter({super.key});
  @override
  State<Counter> createState() => _CounterState();
}

class _CounterState extends State<Counter> {
  int n = 0;
  @override
  Widget build(BuildContext context) =>
      TextButton(onPressed: () => setState(() => n++), child: Text('count $n'));
}

void main() {
  setUpAll(() async {
    final f = FontLoader('Inter');
    for (final n in ['Regular', 'Medium', 'SemiBold']) {
      f.addFont(
        Future.value(
          ByteData.sublistView(File('fonts/Inter-$n.ttf').readAsBytesSync()),
        ),
      );
    }
    await f.load();
  });

  group('yearError', () {
    test('empty is fine', () => expect(yearError('', 2026), isNull));
    test('valid range', () {
      expect(yearError('1900', 2026), isNull);
      expect(yearError('2027', 2026), isNull);
    });
    test('bad values', () {
      for (final s in ['1899', '2028', 'abc', '20', '-2000', '19999']) {
        expect(yearError(s, 2026), isNotNull, reason: s);
      }
    });
  });

  testWidgets('shell: tabs, labels, map state kept', (t) async {
    small(t);
    await t.pumpWidget(
      app(
        const Shell(
          mapTab: Counter(),
          statsTab: PlaceholderTab(
            title: 'Stats',
            text: 'Coming in the next step',
          ),
          settingsTab: PlaceholderTab(
            title: 'Settings',
            text: 'Coming in the next step',
          ),
        ),
      ),
    );
    for (final l in ['Map', 'Stats', 'Settings']) {
      expect(find.text(l), findsOneWidget);
    }
    await t.tap(find.text('count 0'));
    await t.pump();
    expect(find.text('count 1'), findsOneWidget);
    await t.tap(find.text('Settings'));
    await t.pumpAndSettle();
    expect(find.text('Coming in the next step'), findsOneWidget);
    await t.tap(find.text('Map'));
    await t.pumpAndSettle();
    expect(find.text('count 1'), findsOneWidget);
    expect(find.byType(IndexedStack), findsOneWidget);
  });

  testWidgets('shell: no overflow at 200% text', (t) async {
    small(t);
    await t.pumpWidget(
      app(
        const Shell(
          mapTab: SizedBox(),
          statsTab: SizedBox(),
          settingsTab: SizedBox(),
        ),
        scale: 2,
      ),
    );
    expect(t.takeException(), isNull);
  });

  testWidgets('map tab: toggle semantics, legend, banners', (t) async {
    small(t);
    final globe = ValueNotifier(false);
    final err = ValueNotifier<String?>('Map failed to load');
    final note = ValueNotifier<String?>(null);
    var toggled = 0;
    await t.pumpWidget(
      app(
        Scaffold(
          body: MapTabView(
            mapSlot: const SizedBox.expand(key: Key('map')),
            globe: globe,
            onToggleGlobe: () => toggled++,
            error: err,
            note: note,
            banner: const Text('backup'),
          ),
        ),
      ),
    );
    expect(find.bySemanticsLabel('Show globe'), findsOneWidget);
    await t.tap(find.bySemanticsLabel('Show globe'));
    expect(toggled, 1);
    globe.value = true;
    await t.pump();
    expect(find.bySemanticsLabel('Show flat map'), findsOneWidget);
    for (final l in ['Been', 'Lived', 'Wishlist']) {
      expect(find.text(l), findsOneWidget);
    }
    expect(find.text('backup'), findsOneWidget);
    expect(find.text('Map failed to load'), findsOneWidget);
    await t.tap(find.byIcon(Icons.close_rounded));
    await t.pump();
    expect(find.text('Map failed to load'), findsNothing);
    await t.tap(find.byIcon(Icons.expand_less_rounded));
    await t.pump();
    expect(find.text('Wishlist'), findsNothing);
    expect(find.byIcon(Icons.layers_outlined), findsOneWidget);
  });

  testWidgets('map tab: 200% text, no overflow', (t) async {
    small(t);
    await t.pumpWidget(
      app(
        Scaffold(
          body: MapTabView(
            mapSlot: const SizedBox.expand(),
            globe: ValueNotifier(false),
            onToggleGlobe: () {},
            error: ValueNotifier<String?>(
              'A long error message that must stay on one line',
            ),
            note: ValueNotifier<String?>(
              'A long note that must stay on one line too',
            ),
          ),
        ),
        scale: 2,
      ),
    );
    expect(t.takeException(), isNull);
  });

  group('country sheet', () {
    late List<String> calls;
    Future<void> open(
      WidgetTester t, {
      PlaceStatus? status,
      double scale = 1,
      int visits = 0,
      String notes = '',
    }) async {
      small(t);
      calls = [];
      await t.pumpWidget(
        app(
          Scaffold(
            body: CountrySheetView(
              iso3: 'MYS',
              name: 'Malaysia',
              status: status,
              visits: visits,
              notes: notes,
              onStatus: (s) => calls.add('status ${s.name}'),
              onClear: () => calls.add('clear'),
              onDetails: ({year, visits, notes}) => calls.add(
                'details $year $visits ${notes == null ? null : "'$notes'"}',
              ),
            ),
          ),
          scale: scale,
        ),
      );
    }

    testWidgets('status buttons call back; clear only with status', (t) async {
      await open(t);
      expect(find.text('Clear'), findsNothing);
      await t.tap(find.text('Lived'));
      await t.pump();
      expect(calls, ['status lived']);
      expect(find.text('Clear'), findsOneWidget);
      await t.tap(find.text('Clear'));
      await t.pump();
      expect(calls.last, 'clear');
      expect(find.text('Clear'), findsNothing);
    });

    testWidgets('active state is marked beyond colour', (t) async {
      await open(t, status: PlaceStatus.been);
      final h = t.ensureSemantics();
      expect(
        t.getSemantics(find.bySemanticsLabel('Been')),
        isSemantics(isSelected: true, isButton: true),
      );
      expect(
        t.getSemantics(find.bySemanticsLabel('Lived')),
        isSemantics(isSelected: false, isButton: true),
      );
      expect(
        t
            .widgetList<AnimatedOpacity>(find.byType(AnimatedOpacity))
            .where((o) => o.opacity == 1),
        hasLength(1),
      );
      h.dispose();
    });

    testWidgets('year error shows; valid year calls back', (t) async {
      await open(t);
      await t.enterText(find.byType(TextField).first, '1850');
      await t.pump();
      expect(find.textContaining('Enter a year from 1900'), findsOneWidget);
      expect(calls, isEmpty);
      await t.enterText(find.byType(TextField).first, '2019');
      await t.pump();
      expect(find.textContaining('Enter a year'), findsNothing);
      expect(calls.last, 'details 2019 null null');
    });

    testWidgets('visits stepper limits', (t) async {
      await open(t, status: PlaceStatus.been, visits: 1);
      await t.tap(find.bySemanticsLabel('Fewer visits'));
      await t.pump();
      expect(find.text('0'), findsOneWidget);
      expect(calls.last, 'details null 0 null');
      await t.tap(find.bySemanticsLabel('Fewer visits'));
      await t.pump();
      expect(calls.length, 1); // disabled at 0
      await t.tap(find.bySemanticsLabel('More visits'));
      await t.pump();
      expect(calls.last, 'details null 1 null');
    });

    testWidgets('notes: clearing sends empty string', (t) async {
      await open(t, notes: 'hello');
      await t.enterText(find.byType(TextField).last, '');
      await t.pump();
      expect(calls.last, "details null null ''");
    });

    testWidgets('notes counter at 18000', (t) async {
      await open(t);
      await t.enterText(find.byType(TextField).last, 'a' * 18000);
      await t.pump();
      expect(find.text('18000 of 20000 characters'), findsOneWidget);
    });

    testWidgets('360x640, 200% text, keyboard: no overflow', (t) async {
      await open(t, status: PlaceStatus.wishlist, scale: 2, visits: 3);
      expect(t.takeException(), isNull);
      t.view.viewInsets = const FakeViewPadding(bottom: 280);
      addTearDown(t.view.resetViewInsets);
      await t.pump();
      expect(t.takeException(), isNull);
    });

    testWidgets('showCountrySheet opens a sheet', (t) async {
      small(t);
      await t.pumpWidget(
        app(
          Builder(
            builder: (c) => TextButton(
              onPressed: () => showCountrySheet(
                c,
                iso3: 'JPN',
                name: 'Japan',
                status: null,
                onStatus: (_) {},
                onClear: () {},
                onDetails: ({year, visits, notes}) {},
              ),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      expect(find.text('Japan'), findsOneWidget);
      expect(find.byKey(const Key('country-sheet-JPN')), findsOneWidget);
    });
  });

  testWidgets('placeholder tab: action button is a normal height', (t) async {
    small(t);
    await t.pumpWidget(
      app(
        PlaceholderTab(
          title: 'Settings',
          text: 'Settings come in a later version.',
          action: AppButton(
            label: 'Debug screens (M0)',
            icon: Icons.bug_report_outlined,
            variant: AppButtonVariant.secondary,
            onPressed: () {},
          ),
        ),
        scale: 1.3,
      ),
    );
    final size = t.getSize(find.byType(AppButton));
    expect(size.height, lessThanOrEqualTo(60));
    expect(size.height, greaterThanOrEqualTo(48));
    expect(t.takeException(), isNull);
  });

  testWidgets('bootstrap error: retry', (t) async {
    small(t);
    var n = 0;
    await t.pumpWidget(app(BootstrapErrorView(onRetry: () => n++), scale: 2));
    expect(find.text('Could not open your data'), findsOneWidget);
    await t.tap(find.text('Try again'));
    expect(n, 1);
    expect(t.takeException(), isNull);
  });
}
