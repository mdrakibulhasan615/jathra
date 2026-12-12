import 'dart:typed_data';

import 'package:flutter/foundation.dart' show compute;

import 'photo_codec.dart';
import 'photo_gallery.dart';
import 'photo_store.dart';

typedef PhotoPrepare = PhotoBlobs Function(Uint8List, {required int maxBytes});

// Isolate entry point: top-level so compute() sends only (prepare, maxBytes, src), never the store.
PhotoBlobs _prep((PhotoPrepare, int, Uint8List) m) => m.$1(m.$3, maxBytes: m.$2);

/// Add pipeline: pick -> client place-limit check -> prepare (server maxBytes) -> store.add.
/// The server trigger enforces the total limit. Errors propagate to the gallery.
PhotoAdder makePhotoAdder({
  required PhotoStore store,
  required Future<Uint8List?> Function() pick,
  PhotoPrepare prepare = preparePhoto,
  String? climbId,
}) =>
    (placeId) async {
      final src = await pick();
      if (src == null) return false;
      final limits = await store.limits();
      final here = await store.list(placeId);
      if (here.length >= limits.perPlace) throw PhotoLimitReached(PhotoLimitKind.place, limits.perPlace);
      // Decode/encode off the UI isolate; [prepare] must be a top-level or static function.
      final b = await compute(_prep, (prepare, limits.maxBytes, src));
      await store.add(placeId, full: b.full, thumb: b.thumb, width: b.width, height: b.height, climbId: climbId);
      return true;
    };
