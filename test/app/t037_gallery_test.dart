// T-037 (tester, written first). Contract for the Builder:
//   Photo gets `String? climbId` (optional named ctor arg); PhotoStore.add(..., {String? climbId});
//   makePhotoAdder(..., String? climbId) passes it to store.add (new photo links to the LATEST climb of the peak).
//   PhotoGallery(placeId: 'peak:Q..') shows the hint "Private by default" only when store != null (signed in).
//   Guest (store null): "Sign in to add photos", no 'photo-add', no hint.
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/design/design.dart';
import 'package:summit_tracker/photos/photo_adder.dart';
import 'package:summit_tracker/photos/photo_codec.dart';
import 'package:summit_tracker/photos/photo_gallery.dart';
import 'package:summit_tracker/photos/photo_store.dart';

import 'fakes.dart';
import 'helpers.dart';

/// Records the climbId that the adder passes (override adds the named arg the interface will get).
class _Store extends FakePhotoStore {
  String? lastClimbId = 'unset';
  @override
  Future<Photo> add(String placeId,
      {required Uint8List full, required Uint8List thumb, required int width, required int height, String? climbId}) {
    lastClimbId = climbId;
    return super.add(placeId, full: full, thumb: thumb, width: width, height: height);
  }
}

PhotoBlobs _prep(Uint8List src, {required int maxBytes}) =>
    PhotoBlobs(full: Uint8List(7), thumb: Uint8List(3), width: 40, height: 30);
Future<Uint8List?> _pick() async => Uint8List.fromList([1, 2, 3]);

Future<void> _pump(WidgetTester t, PhotoStore? store) async {
  await t.pumpWidget(MaterialApp(
    theme: buildTheme(),
    home: Scaffold(body: SingleChildScrollView(child: PhotoGallery(placeId: 'peak:Q1', store: store, onAdd: (_) async => false))),
  ));
  await t.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFont);

  testWidgets('guest: sign-in row, no "+", no privacy hint', (t) async {
    await _pump(t, null);
    expect(find.text('Sign in to add photos'), findsOneWidget);
    expect(find.byKey(const Key('photo-add')), findsNothing);
    expect(find.text('Private by default'), findsNothing);
  });

  testWidgets('signed in: "+" and "Private by default"', (t) async {
    await _pump(t, FakePhotoStore());
    expect(find.byKey(const Key('photo-add')), findsOneWidget);
    expect(find.text('Private by default'), findsOneWidget);
  });

  test('adder passes climbId to store.add', () async {
    final s = _Store();
    final add = makePhotoAdder(store: s, pick: _pick, prepare: _prep, climbId: 'c1');
    expect(await add('peak:Q1'), isTrue);
    expect(s.lastClimbId, 'c1');
  });

  test('adder without climbId passes null (country photos unchanged)', () async {
    final s = _Store();
    expect(await makePhotoAdder(store: s, pick: _pick, prepare: _prep)('place:MYS'), isTrue);
    expect(s.lastClimbId, isNull);
  });
}
