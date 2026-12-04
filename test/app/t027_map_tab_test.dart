// T-027 widget path: legend chip tap through MapTab filters the probe; a hidden country still opens its sheet.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/app/app_scope.dart';
import 'package:summit_tracker/app/bootstrap.dart';
import 'package:summit_tracker/app/map/map_session.dart';
import 'package:summit_tracker/app/map/map_tab.dart';
import 'package:summit_tracker/app/map/status_colors.dart';
import 'package:summit_tracker/app/settings/settings_service.dart';
import 'package:summit_tracker/data/data.dart';

import 'fakes.dart';

void main() {
  testWidgets('chip tap hides Been on the probe; hidden country tap opens the sheet; repo untouched', (t) async {
    final repo = FakeRepo();
    final flat = FakeProbe();
    final db = AppDb.memory();
    final session = MapSession(flatFactory: () => flat, globeFactory: FakeProbe.new, knownIds: {'MYS', 'JPN'});
    addTearDown(session.dispose);
    await t.pumpWidget(MaterialApp(
      home: Scaffold(
        body: AppScope(
          services: AppServices(
            db: db,
            repo: repo,
            guest: GuestService(db),
            settings: SettingsService(db),
            countryNames: {'MYS': 'Malaysia', 'JPN': 'Japan'},
          ),
          child: MapTab(session: session),
        ),
      ),
    ));
    repo.marks.add({'MYS': PlaceStatus.been, 'JPN': PlaceStatus.lived});
    await t.pump();
    expect(flat.marks, {'MYS': Status.been, 'JPN': Status.lived});

    await t.tap(find.text('Been'));
    await t.pumpAndSettle();
    expect(flat.marks, {'JPN': Status.lived}, reason: 'Been tint, pattern and dot inputs are gone');
    expect(session.shown.value, {Status.lived, Status.wishlist});
    expect(repo.calls, isEmpty, reason: 'the filter never writes marks (Stats read the repo)');

    flat.taps.add('MYS');
    await t.pumpAndSettle();
    expect(find.byKey(const Key('country-sheet-MYS')), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await db.close();
  });
}
