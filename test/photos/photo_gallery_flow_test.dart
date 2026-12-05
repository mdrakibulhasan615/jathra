// T-012 gallery flows with a fake store: guest, limit message, broken thumb delete, Cancel-first dialog.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/design/design.dart';
import 'package:summit_tracker/photos/photo_gallery.dart';
import 'package:summit_tracker/photos/photo_store.dart';

import '../app/fakes.dart';

Future<void> pumpGallery(WidgetTester t, {PhotoStore? store, PhotoAdder? onAdd}) async {
  await t.pumpWidget(MaterialApp(
    theme: buildTheme(),
    home: Scaffold(
      body: SingleChildScrollView(
        child: PhotoGallery(placeId: 'place:MYS', store: store, onAdd: onAdd ?? (_) async => false),
      ),
    ),
  ));
  await t.pumpAndSettle();
}

/// Store with one photo whose thumb has no signed URL (broken tile).
FakePhotoStore brokenStore() {
  final s = FakePhotoStore()..photos.add(FakePhotoStore.make('a'));
  s.broken.add(s.photos.first.thumbPath);
  return s;
}

void main() {
  testWidgets('guest: "Sign in to add photos", no add tile', (t) async {
    await pumpGallery(t, store: null);
    expect(find.text('Sign in to add photos'), findsOneWidget);
    expect(find.byKey(const Key('photo-add')), findsNothing);
  });

  testWidgets('limit reached on add: clear message with the limit', (t) async {
    await pumpGallery(t, store: FakePhotoStore(), onAdd: (_) async => throw const PhotoLimitReached(PhotoLimitKind.place, 5));
    await t.tap(find.byKey(const Key('photo-add')));
    await t.pumpAndSettle();
    expect(find.textContaining('max photos (5)'), findsOneWidget);
  });

  testWidgets('total limit message', (t) async {
    await pumpGallery(t, store: FakePhotoStore(), onAdd: (_) async => throw const PhotoLimitReached(PhotoLimitKind.total, 20));
    await t.tap(find.byKey(const Key('photo-add')));
    await t.pumpAndSettle();
    expect(find.textContaining('photo limit (20)'), findsOneWidget);
  });

  testWidgets('add ok -> list reloads with the new photo', (t) async {
    final store = FakePhotoStore();
    await pumpGallery(t, store: store, onAdd: (p) async {
      store.photos.add(FakePhotoStore.make('new', placeId: p));
      store.broken.add('u/new_t.jpg');
      return true;
    });
    expect(find.byKey(const Key('photo-new')), findsNothing);
    await t.tap(find.byKey(const Key('photo-add')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('photo-new')), findsOneWidget);
  });

  testWidgets('broken thumb is still deletable (long press -> Delete)', (t) async {
    final store = brokenStore();
    await pumpGallery(t, store: store);
    await t.longPress(find.byKey(const Key('photo-a')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('photo-delete-confirm')));
    await t.pumpAndSettle();
    expect(store.calls, contains('delete a'));
    expect(find.byKey(const Key('photo-a')), findsNothing);
  });

  testWidgets('delete dialog: Cancel comes first, has focus, and cancels', (t) async {
    final store = brokenStore();
    await pumpGallery(t, store: store);
    await t.longPress(find.byKey(const Key('photo-a')));
    await t.pumpAndSettle();
    final cancel = find.text('Cancel'), del = find.byKey(const Key('photo-delete-confirm'));
    expect(t.getTopLeft(cancel).dy < t.getTopLeft(del).dy || t.getTopLeft(cancel).dx < t.getTopLeft(del).dx, isTrue,
        reason: 'Cancel before Delete');
    expect(t.widget<AppButton>(find.ancestor(of: cancel, matching: find.byType(AppButton)).first).autofocus, isTrue);
    await t.tap(cancel);
    await t.pumpAndSettle();
    expect(store.calls.where((c) => c.startsWith('delete')), isEmpty);
    expect(find.byKey(const Key('photo-a')), findsOneWidget);
  });

  testWidgets('delete failure keeps the photo and shows a message', (t) async {
    final store = brokenStore()..failDelete = const PhotoOffline();
    await pumpGallery(t, store: store);
    await t.longPress(find.byKey(const Key('photo-a')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('photo-delete-confirm')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('photo-a')), findsOneWidget);
    expect(find.textContaining('No connection'), findsOneWidget);
  });

  testWidgets('row not deleted (store throws PhotoUploadFailed) -> "Delete failed"', (t) async {
    final store = brokenStore()..failDelete = const PhotoUploadFailed();
    await pumpGallery(t, store: store);
    await t.longPress(find.byKey(const Key('photo-a')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('photo-delete-confirm')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('photo-a')), findsOneWidget);
    expect(find.text('Delete failed. Try again.'), findsOneWidget);
  });
}
