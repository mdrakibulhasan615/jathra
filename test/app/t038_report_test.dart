// T-038 (written first). Contract for the Builder (lib/app/mountains/peak_report_sheet.dart):
//   enum PeakReportType { missing, error }
//   typedef PeakReportInput = ({String name, String? country, int? heightM, String? note}); // empty/trimmed -> null
//   class PeakReportLimitException implements Exception  // onSend throws it on server error report_limit_daily
//   Future<void> showPeakReportSheet(BuildContext, {required PeakReportType type, Peak? peak, String? prefillName,
//     required bool signedIn, required Future<void> Function(PeakReportInput) onSend, VoidCallback? onSignIn})
//   Field order (EditableText): Name, Country, Height, Note. View only; the caller adds type/peak_id.
// Entry points already exist as view params: MountainPageView.onReportError, MountainsTabView.onRequestPeak.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/app/mountains/mountain_page_view.dart';
import 'package:summit_tracker/app/mountains/mountains_tab_view.dart';
import 'package:summit_tracker/app/mountains/peak_report_sheet.dart';
import 'package:summit_tracker/data/db/app_db.dart' show Peak;
import 'package:summit_tracker/data/peaks_repository.dart';
import 'package:summit_tracker/design/design.dart';

import 'helpers.dart';

const _peak = Peak(id: 'peak:Q1', name: 'Mount Kinabalu', height: 4095, lat: 0, lon: 0, range: 'Crocker Range');
const _guestText = 'Sign in to send reports and requests.';

class _Host {
  final sent = <PeakReportInput>[];
  int signIn = 0;
}

Future<_Host> _open(
  WidgetTester t, {
  PeakReportType type = PeakReportType.error,
  bool signedIn = true,
  String? prefill,
  Future<void> Function(PeakReportInput)? onSend,
}) async {
  t.view.physicalSize = const Size(400, 900);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final h = _Host();
  await t.pumpWidget(MaterialApp(
    theme: buildTheme(),
    home: Builder(
      builder: (c) => Center(
        child: GestureDetector(
          onTap: () => showPeakReportSheet(
            c,
            type: type,
            peak: type == PeakReportType.error ? _peak : null,
            prefillName: prefill,
            signedIn: signedIn,
            onSend: onSend ?? (v) async => h.sent.add(v),
            onSignIn: () => h.signIn++,
          ),
          child: const Text('open'),
        ),
      ),
    ),
  ));
  await t.tap(find.text('open'));
  await t.pumpAndSettle();
  return h;
}

Finder get _fields => find.byType(EditableText);

void main() {
  setUpAll(loadAppFont);

  testWidgets('guest: sign-in banner, no form, Sign in button closes sheet and calls onSignIn', (t) async {
    final h = await _open(t, signedIn: false);
    expect(find.text(_guestText), findsOneWidget);
    expect(_fields, findsNothing);
    expect(find.text('Send report'), findsNothing);
    await t.tap(find.text('Sign in'));
    await t.pumpAndSettle();
    expect(h.signIn, 1);
    expect(find.text(_guestText), findsNothing);
  });

  testWidgets('error type: title, context line, name prefilled, button Send report, no-location line', (t) async {
    await _open(t);
    expect(find.text('Report an error'), findsWidgets);
    expect(find.textContaining('Mount Kinabalu · '), findsOneWidget);
    expect(find.text('Send report'), findsOneWidget);
    expect(find.text('We do not send your location.'), findsOneWidget);
    expect(find.text('Cancel'), findsNothing);
  });

  testWidgets('missing type: title, query prefilled, button Send request', (t) async {
    await _open(t, type: PeakReportType.missing, prefill: 'Mt Foo');
    expect(find.text('Request this peak'), findsWidgets);
    expect(find.text('Send request'), findsOneWidget);
    expect(find.text('Mt Foo'), findsOneWidget);
  });

  testWidgets('submit sends trimmed fields; empty -> null; sheet moves to Thank you step', (t) async {
    final h = await _open(t, type: PeakReportType.missing, prefill: '  Mt Foo ');
    await t.tap(find.text('Send request'));
    await t.pumpAndSettle();
    expect(h.sent, hasLength(1));
    expect(h.sent.single, (name: 'Mt Foo', country: null, heightM: null, note: null));
    expect(find.text('Thank you'), findsOneWidget);
    expect(find.text('We read every report. It may take a while before a peak changes.'), findsOneWidget);
    await t.tap(find.text('Done'));
    await t.pumpAndSettle();
    expect(find.text('Thank you'), findsNothing);
  });

  testWidgets('submit with all fields', (t) async {
    final h = await _open(t, type: PeakReportType.missing);
    await t.enterText(_fields.at(0), ' Mt Foo ');
    await t.enterText(_fields.at(1), ' Malaysia ');
    await t.enterText(_fields.at(2), '2400');
    await t.enterText(_fields.at(3), '  Seen on a map.  ');
    await t.pump();
    await t.tap(find.text('Send request'));
    await t.pumpAndSettle();
    expect(h.sent.single, (name: 'Mt Foo', country: 'Malaysia', heightM: 2400, note: 'Seen on a map.'));
  });

  testWidgets('empty name is refused, nothing sent', (t) async {
    final h = await _open(t, type: PeakReportType.missing);
    await t.tap(find.text('Send request'));
    await t.pumpAndSettle();
    expect(h.sent, isEmpty);
    expect(find.text('Thank you'), findsNothing);
  });

  testWidgets('height outside 1..9000 shows "Enter 1 to 9000", nothing sent', (t) async {
    final h = await _open(t, type: PeakReportType.missing, prefill: 'Mt Foo');
    for (final v in ['9001', '0']) {
      await t.enterText(_fields.at(2), v);
      await t.pump();
      await t.tap(find.text('Send request'));
      await t.pumpAndSettle();
      expect(find.text('Enter 1 to 9000'), findsOneWidget, reason: v);
    }
    expect(h.sent, isEmpty);
  });

  testWidgets('note counter "n / 500"', (t) async {
    await _open(t, type: PeakReportType.missing);
    expect(find.text('0 / 500'), findsOneWidget);
    await t.enterText(_fields.at(3), 'Hello');
    await t.pump();
    expect(find.text('5 / 500'), findsOneWidget);
  });

  testWidgets('limit error: banner text, form kept, no Thank you', (t) async {
    await _open(t, type: PeakReportType.missing, prefill: 'Mt Foo', onSend: (_) async => throw PeakReportLimitException());
    await t.tap(find.text('Send request'));
    await t.pumpAndSettle();
    expect(find.text('You sent 10 reports today. Try again tomorrow.'), findsOneWidget);
    expect(find.text('Mt Foo'), findsOneWidget, reason: 'text kept');
    expect(find.text('Thank you'), findsNothing);
  });

  testWidgets('other error: connection text, form kept', (t) async {
    await _open(t, type: PeakReportType.missing, prefill: 'Mt Foo', onSend: (_) async => throw Exception('boom'));
    await t.tap(find.text('Send request'));
    await t.pumpAndSettle();
    expect(find.text('The report did not send. Check your connection and try again.'), findsOneWidget);
    expect(find.text('Mt Foo'), findsOneWidget);
  });

  testWidgets('busy: shows Sending… while onSend is pending', (t) async {
    final c = Completer<void>();
    await _open(t, type: PeakReportType.missing, prefill: 'Mt Foo', onSend: (_) => c.future);
    await t.tap(find.text('Send request'));
    await t.pump();
    expect(find.text('Sending…'), findsOneWidget);
    c.complete();
    await t.pumpAndSettle();
    expect(find.text('Thank you'), findsOneWidget);
  });

  // Entry points.
  testWidgets('mountain page: Report an error row with sub text calls onReportError', (t) async {
    t.view.physicalSize = const Size(400, 2000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    var n = 0;
    await t.pumpWidget(MaterialApp(
      theme: buildTheme(),
      home: MountainPageView(
        data: MountainPageData(
          peak: _peak,
          countries: const [(id: 'MYS', name: 'Malaysia', rank: 1)],
          jathraRank: 1,
          jathraTotal: 2,
          challenges: const [],
          climbs: const [],
          wishlisted: false,
          offer: const [],
        ),
        onToggleWishlist: () {},
        onSaveClimb: (v, e) async {},
        onDeleteClimb: (_) async {},
        onMarkBeen: (_) async {},
        onReportError: () => n++,
      ),
    ));
    await t.pumpAndSettle();
    expect(find.text('Wrong name, height or country'), findsOneWidget);
    await t.tap(find.text('Report an error'));
    await t.pump();
    expect(n, 1);
  });

  Future<void> pumpTab(WidgetTester t, {ValueChanged<String>? onRequest}) async {
    t.view.physicalSize = const Size(400, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      theme: buildTheme(),
      home: MountainsTabView(
        loadScope: (_) async => [RankedPeak(_peak, 1)],
        countriesOf: const {},
        countryNames: const {},
        climbed: const {},
        challenges: const [],
        onOpenPeak: (_) {},
        onRequestPeak: onRequest,
      ),
    ));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'zzz');
    await t.pumpAndSettle();
  }

  testWidgets('empty search: Request this peak row is tappable, passes the query, no Coming soon', (t) async {
    final got = <String>[];
    await pumpTab(t, onRequest: got.add);
    expect(find.text('Coming soon'), findsNothing);
    await t.tap(find.text('Request this peak'));
    await t.pump();
    expect(got, ['zzz']);
  });

  testWidgets('empty search without a handler never shows the Coming soon look', (t) async {
    await pumpTab(t);
    expect(find.text('Request this peak'), findsOneWidget);
    expect(find.text('Coming soon'), findsNothing);
  });
}
