// T-012 add pipeline (Builder): lib/photos/photo_adder.dart
//   PhotoAdder makePhotoAdder({required PhotoStore store, required Future<Uint8List?> Function() pick,
//     PhotoBlobs Function(Uint8List, {required int maxBytes}) prepare = preparePhoto})
// Order: pick -> client place-limit check -> prepare (maxBytes from limits) -> store.add. Errors propagate.
// prepare may run in another isolate (compute), so fakes signal through throws/return values, not shared state.
import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:summit_tracker/photos/photo_adder.dart';
import 'package:summit_tracker/photos/photo_codec.dart';
import 'package:summit_tracker/photos/photo_store.dart';

import '../app/fakes.dart';

PhotoBlobs okPrepare(Uint8List src, {required int maxBytes}) =>
    PhotoBlobs(full: Uint8List(maxBytes == 409600 ? 7 : 1), thumb: Uint8List(3), width: 40, height: 30);
PhotoBlobs mustNotPrepare(Uint8List src, {required int maxBytes}) => throw StateError('prepare called');
PhotoBlobs tooLarge(Uint8List src, {required int maxBytes}) => throw const PhotoTooLarge();

Future<Uint8List?> pickOne() async => Uint8List.fromList([1, 2, 3]);
Future<Uint8List?> pickNone() async => null;

void main() {
  test('happy path: prepares with server maxBytes and adds -> true', () async {
    final store = FakePhotoStore();
    final add = makePhotoAdder(store: store, pick: pickOne, prepare: okPrepare);
    expect(await add('place:MYS'), isTrue);
    expect(store.calls.where((c) => c.startsWith('add')), ['add place:MYS 7 3 40x30']);
  });

  test('picker cancel -> false, nothing added', () async {
    final store = FakePhotoStore();
    final add = makePhotoAdder(store: store, pick: pickNone, prepare: mustNotPrepare);
    expect(await add('place:MYS'), isFalse);
    expect(store.calls.where((c) => c.startsWith('add')), isEmpty);
  });

  test('place limit reached -> PhotoLimitReached(place) before prepare/add', () async {
    final store = FakePhotoStore(limit: const PhotoLimits(total: 20, perPlace: 1, maxBytes: 409600))
      ..photos.add(FakePhotoStore.make('a'));
    final add = makePhotoAdder(store: store, pick: pickOne, prepare: mustNotPrepare);
    await expectLater(
      add('place:MYS'),
      throwsA(isA<PhotoLimitReached>().having((e) => e.kind, 'kind', PhotoLimitKind.place).having((e) => e.limit, 'limit', 1)),
    );
    expect(store.calls.where((c) => c.startsWith('add')), isEmpty);
  });

  test('other place at its limit does not block this place', () async {
    final store = FakePhotoStore(limit: const PhotoLimits(total: 20, perPlace: 1, maxBytes: 409600))
      ..photos.add(FakePhotoStore.make('a', placeId: 'place:JPN'));
    final add = makePhotoAdder(store: store, pick: pickOne, prepare: okPrepare);
    expect(await add('place:MYS'), isTrue);
  });

  test('codec error propagates, nothing added', () async {
    final store = FakePhotoStore();
    final add = makePhotoAdder(store: store, pick: pickOne, prepare: tooLarge);
    await expectLater(add('place:MYS'), throwsA(isA<PhotoTooLarge>()));
    expect(store.calls.where((c) => c.startsWith('add')), isEmpty);
  });

  test('store.add failure propagates', () async {
    final store = FakePhotoStore()..failAdd = const PhotoUploadFailed();
    final add = makePhotoAdder(store: store, pick: pickOne, prepare: okPrepare);
    await expectLater(add('place:MYS'), throwsA(isA<PhotoUploadFailed>()));
  });

  test('server limit from store.add propagates', () async {
    final store = FakePhotoStore()..failAdd = const PhotoLimitReached(PhotoLimitKind.total, 20);
    final add = makePhotoAdder(store: store, pick: pickOne, prepare: okPrepare);
    await expectLater(add('place:MYS'), throwsA(isA<PhotoLimitReached>().having((e) => e.kind, 'kind', PhotoLimitKind.total)));
  });

  // Real store (SupabaseClient) holds sockets/ports. The compute() message must not drag the store along.
  test('store with unsendable state (ReceivePort) still adds via compute', () async {
    final store = _PortStore();
    addTearDown(store.port.close);
    final add = makePhotoAdder(store: store, pick: pickOne, prepare: okPrepare);
    expect(await add('place:MYS'), isTrue);
    expect(store.calls.where((c) => c.startsWith('add')), ['add place:MYS 7 3 40x30']);
  });
}

class _PortStore extends FakePhotoStore {
  final port = ReceivePort();
}
