import 'dart:typed_data';

/// One private photo row (public.photos). [path] / [thumbPath] are storage object names in bucket 'photos'.
class Photo {
  const Photo({
    required this.id,
    required this.placeId,
    required this.path,
    required this.thumbPath,
    required this.bytes,
    required this.width,
    required this.height,
    required this.createdAt,
    this.caption,
    this.climbId,
  });

  final String id, placeId, path, thumbPath;
  final int bytes, width, height;
  final DateTime createdAt;
  final String? caption;

  /// Climb this photo belongs to (peak photos only; null for countries or after the climb is deleted).
  final String? climbId;
}

/// Plan limits from server config (D8).
class PhotoLimits {
  const PhotoLimits({required this.total, required this.perPlace, required this.maxBytes});
  final int total, perPlace, maxBytes;
}

enum PhotoLimitKind { total, place }

/// The user or the place is at its plan limit. [limit] comes from the server HINT or [PhotoLimits].
class PhotoLimitReached implements Exception {
  const PhotoLimitReached(this.kind, this.limit);
  final PhotoLimitKind kind;
  final int limit;
}

/// Still above the size limit after compression (codec or server photo_too_large).
class PhotoTooLarge implements Exception {
  const PhotoTooLarge();
}

/// The picked file is not an image the codec can read.
class PhotoUnreadable implements Exception {
  const PhotoUnreadable();
}

/// No network.
class PhotoOffline implements Exception {
  const PhotoOffline();
}

/// Any other upload error (the store already rolled back the row), or a delete that removed no row.
class PhotoUploadFailed implements Exception {
  const PhotoUploadFailed();
}

/// Online-only private photo store. Signed-in users only (guest = no store).
abstract interface class PhotoStore {
  Future<PhotoLimits> limits();

  /// Photos of one place, oldest first.
  Future<List<Photo>> list(String placeId);

  /// All own photos, oldest first (data export).
  Future<List<Photo>> listAll();

  /// Inserts the row, then uploads thumb + full. Throws the errors above.
  Future<Photo> add(String placeId, {required Uint8List full, required Uint8List thumb, required int width, required int height, String? climbId});

  /// Removes the objects, then the row.
  Future<void> delete(Photo photo);

  /// Signed URLs by object path. A path that fails is missing from the map.
  Future<Map<String, String>> signedUrls(List<String> paths, {Duration expiresIn = const Duration(hours: 1)});
}
