// T-036 (tester): no overflow on the Mountain page, Log a climb sheet, border offer step and delete dialog
// at 360 / 412 dp and text 1.0 / 1.3 (long names, all climb fields, 2 photo warning).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/app/mountains/mountain_page_view.dart';
import 'package:summit_tracker/data/db/app_db.dart' show Climb, Peak;
import 'package:summit_tracker/design/design.dart';

import 'helpers.dart';

Climb _c(String id, int y, int? m, int? d, {String? route, String? partners, String? notes}) => Climb(
    id: id, peakId: 'peak:Q1', year: y, month: m, day: d, route: route, partners: partners, notes: notes,
    createdAt: DateTime.utc(2026), updatedAt: DateTime.utc(2026), dirty: false);

MountainPageData _data(List<Climb> climbs) => MountainPageData(
      peak: const Peak(
          id: 'peak:Q1', name: 'Gunung Tahan Selatan Very Long Peak Name', height: 8849, lat: 0, lon: 0,
          range: 'Mahalangur Himal Long Range Name'),
      countries: const [
        (id: 'COD', name: 'Democratic Republic of the Congo', rank: 1234),
        (id: 'BIH', name: 'Bosnia and Herzegovina', rank: 3),
      ],
      jathraRank: 3324,
      jathraTotal: 3324,
      challenges: const ['seven', '8000', 'hp', 'my10'],
      climbs: climbs,
      wishlisted: true,
      offer: const [('COD', 'Democratic Republic of the Congo'), ('BIH', 'Bosnia and Herzegovina')],
      photoCounts: const {'a': 2},
    );

final _long = _c('a', 2026, 9, 30,
    route: 'R' * 200, partners: 'Partner name ' * 23, notes: 'Long notes with many words. ' * 70);

void main() {
  setUpAll(loadAppFont);

  for (final width in const [360.0, 412.0]) {
    for (final scale in const [1.0, 1.3]) {
      testWidgets('no overflow: $width dp, text ${scale}x', (t) async {
        t.view.devicePixelRatio = 1;
        t.view.physicalSize = Size(width, 800);
        addTearDown(t.view.reset);
        final errors = <String>[];
        final old = FlutterError.onError;
        FlutterError.onError = (d) => errors.add(d.toString().split('\n').take(12).join('\n'));
        Future<void> pump(List<Climb> climbs) => t.pumpWidget(MaterialApp(
              theme: buildTheme(),
              builder: (c, w) => MediaQuery(
                data: MediaQuery.of(c).copyWith(
                    textScaler: TextScaler.linear(scale), padding: const EdgeInsets.only(top: 40, bottom: 24)),
                child: w!,
              ),
              home: MountainPageView(
                data: _data(climbs),
                onToggleWishlist: () {},
                onSaveClimb: (_, _) async {},
                onDeleteClimb: (_) async {},
                onMarkBeen: (_) async {},
                onReportError: () {},
              ),
            ));
        try {
          // Not climbed: Wishlist + Log a climb; sheet with both errors; border offer step.
          await pump(const []);
          await t.pumpAndSettle();
          await t.tap(find.text('Log a climb').last);
          await t.pumpAndSettle();
          await t.tap(find.text('Save climb'));
          await t.pumpAndSettle();
          await t.tap(find.text('Year').first);
          await t.pumpAndSettle();
          await t.tap(find.text('2025').last);
          await t.pumpAndSettle();
          await t.tap(find.text('Save climb'));
          await t.pumpAndSettle();
          expect(find.text('Mark a country as Been?'), findsOneWidget);
          // Climbed: long card, scroll to the end, delete dialog with photo warning.
          await t.pumpWidget(const SizedBox()); // drop the open offer sheet route
          await pump([_long, _c('b', 2019, 3, null), _c('c', 2015, null, null)]);
          await t.pumpAndSettle();
          await t.ensureVisible(find.byIcon(Ph.dotsThree).first);
          await t.pumpAndSettle();
          await t.tap(find.byIcon(Ph.dotsThree).first);
          await t.pumpAndSettle();
          await t.tap(find.text('Delete climb').last);
          await t.pumpAndSettle();
          expect(find.textContaining('2 photos'), findsOneWidget);
          await t.tap(find.text('Cancel'));
          await t.pumpAndSettle();
          await t.scrollUntilVisible(find.text('Report an error'), 300, scrollable: find.byType(Scrollable).first);
          await t.pumpAndSettle();
        } finally {
          FlutterError.onError = old;
        }
        expect(errors, isEmpty, reason: errors.join('\n----\n'));
      });
    }
  }
}
