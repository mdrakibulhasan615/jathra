// T-027 (tests first, part 1): filterMarks and the share screen status filter.
// MapSession and legend tests come after T-024 lands.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/app/map/status_colors.dart';
import 'package:summit_tracker/app/share/share_card.dart';
import 'package:summit_tracker/app/share/share_flow.dart';
import 'package:summit_tracker/app/share/share_page.dart';
import 'package:summit_tracker/data/data.dart';
import 'package:summit_tracker/design/design.dart' show AppButton;

import '../data/data_helpers.dart';
import 'helpers.dart';

const _marks = {
  'u000': PlaceStatus.been,
  'u001': PlaceStatus.lived,
  'u002': PlaceStatus.wishlist,
};

const _shapes = '{"v":1,"scale":10,"shapes":{'
    '"u000":[[0,0,100,0,100,100]],"u001":[[200,0,300,0,300,100]],"u002":[[400,0,500,0,500,100]]}}';

/// Drift `.first` needs real time to finish, so fake pumps alone do not load the page.
Future<void> _waitFor(WidgetTester t, Finder f) async {
  for (var i = 0; i < 50 && f.evaluate().isEmpty; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await t.pump();
  }
  expect(f, findsWidgets);
}

ShareCard _card(WidgetTester t) => t.widget<ShareCard>(find.byType(ShareCard));
ShareView _view(WidgetTester t) => t.widget<ShareView>(find.byType(ShareView));

/// Key labels inside the card only (the chip row also shows the words).
Finder _cardText(String s) => find.descendant(of: find.byType(ShareCard), matching: find.text(s));

void main() {
  group('filterMarks', () {
    test('all shown keeps every mark', () {
      expect(filterMarks(_marks, Status.values.toSet()), _marks);
    });

    test('Been hidden drops only Been', () {
      expect(filterMarks(_marks, {Status.lived, Status.wishlist}), {
        'u001': PlaceStatus.lived,
        'u002': PlaceStatus.wishlist,
      });
    });

    test('T-029: Lived hidden + Been shown maps lived to Been', () {
      expect(filterMarks(_marks, {Status.been}), {'u000': PlaceStatus.been, 'u001': PlaceStatus.been});
      expect(filterMarks(_marks, {Status.been, Status.wishlist}), {
        'u000': PlaceStatus.been,
        'u001': PlaceStatus.been,
        'u002': PlaceStatus.wishlist,
      });
    });

    test('T-029: Lived hidden + Been hidden removes lived', () {
      expect(filterMarks(_marks, {Status.wishlist}), {'u002': PlaceStatus.wishlist});
    });

    test('T-029: Lived shown + Been hidden keeps lived as Lived', () {
      expect(filterMarks(_marks, {Status.lived}), {'u001': PlaceStatus.lived});
    });

    test('all hidden gives an empty map', () {
      expect(filterMarks(_marks, const {}), isEmpty);
    });

    test('empty marks give an empty map', () {
      expect(filterMarks(const {}, Status.values.toSet()), isEmpty);
    });
  });

  group('share filter', () {
    setUpAll(loadAppFont);

    Future<AppDb> open(WidgetTester t) async {
      final db = (await t.runAsync(() async {
        final db = await memDb(countries: fullFixture());
        final repo = DriftPlacesRepository(db);
        for (final e in _marks.entries) {
          await repo.setStatus(e.key, e.value);
        }
        return db;
      }))!;
      await t.pumpWidget(
        host(services(db, DriftPlacesRepository(db)), SharePage(loadShapes: () async => _shapes, share: (_) async {})),
      );
      await _waitFor(t, find.byType(ShareCard));
      return db;
    }

    Future<void> close(WidgetTester t, AppDb db) async {
      await t.pumpWidget(const SizedBox());
      await closeDb(t, db);
    }

    Future<void> toggle(WidgetTester t, Status s) async {
      _view(t).onToggle(s);
      await t.pump();
    }

    testWidgets('default shows Been and Lived; no Wishlist country on the card', (t) async {
      final db = await open(t);
      expect(_view(t).shown, {Status.been, Status.lived});
      expect(_card(t).shown, {Status.been, Status.lived});
      expect(_card(t).statuses, {'u000': PlaceStatus.been, 'u001': PlaceStatus.lived});
      await close(t, db);
    });

    testWidgets('toggle Wishlist adds it to the card; second toggle removes it', (t) async {
      final db = await open(t);
      await toggle(t, Status.wishlist);
      expect(_view(t).shown, {Status.been, Status.lived, Status.wishlist});
      expect(_card(t).statuses, _marks);
      await toggle(t, Status.wishlist);
      expect(_card(t).statuses, isNot(contains('u002')));
      await close(t, db);
    });

    testWidgets('T-029: Lived hidden shows the lived country as Been on the card', (t) async {
      final db = await open(t);
      await toggle(t, Status.lived);
      expect(_card(t).statuses, {'u000': PlaceStatus.been, 'u001': PlaceStatus.been});
      await close(t, db);
    });

    testWidgets('card legend keys follow shown', (t) async {
      final db = await open(t);
      expect(_cardText('Been'), findsOneWidget);
      expect(_cardText('Lived'), findsOneWidget);
      expect(_cardText('Wishlist'), findsNothing);
      await toggle(t, Status.lived);
      await toggle(t, Status.wishlist);
      expect(_cardText('Lived'), findsNothing);
      expect(_cardText('Wishlist'), findsOneWidget);
      await close(t, db);
    });

    testWidgets('all hidden is allowed: plain map, no keys, share still on', (t) async {
      final db = await open(t);
      await toggle(t, Status.been);
      await toggle(t, Status.lived);
      expect(_view(t).shown, isEmpty);
      expect(_card(t).statuses, isEmpty);
      for (final w in ['Been', 'Lived', 'Wishlist']) {
        expect(_cardText(w), findsNothing);
      }
      expect(t.widget<AppButton>(find.byKey(const Key('share-button'))).onPressed, isNotNull);
      await close(t, db);
    });
  });
}
