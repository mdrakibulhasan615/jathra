import 'dart:typed_data';

/// Who sees a photo. The names are the database values.
enum PhotoVisibility { private, friends }

/// One photo row (public.photos). [path] / [thumbPath] are storage object names in bucket 'photos'.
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
    this.visibility = PhotoVisibility.private,
  });

  final String id, placeId, path, thumbPath;
  final int bytes, width, height;
  final DateTime createdAt;
  final String? caption;

  /// Climb this photo belongs to (peak photos only; null for countries or after the climb is deleted).
  final String? climbId;

  final PhotoVisibility visibility;

  Photo withVisibility(PhotoVisibility v) => Photo(
        id: id,
        placeId: placeId,
        path: path,
        thumbPath: thumbPath,
        bytes: bytes,
        width: width,
        height: height,
        createdAt: createdAt,
        caption: caption,
        climbId: climbId,
        visibility: v,
      );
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

/// Online-only photo store. Signed-in users only (guest = no store).
abstract interface class PhotoStore {
  Future<PhotoLimits> limits();

  /// Photos of one place, oldest first.
  Future<List<Photo>> list(String placeId);

  /// All own photos, oldest first (data export).
  Future<List<Photo>> listAll();

  /// Photos that [ownerId] shares with friends, oldest first. The server returns only what the caller may see.
  Future<List<Photo>> listShared(String ownerId);

  /// Own photos only. Throws when no row changed.
  Future<void> setVisibility(Photo photo, PhotoVisibility visibility);

  /// Inserts the row, then uploads thumb + full. Throws the errors above.
  Future<Photo> add(String placeId, {required Uint8List full, required Uint8List thumb, required int width, required int height, String? climbId});

  /// Removes the objects, then the row.
  Future<void> delete(Photo photo);

  /// Signed URLs by object path. A path that fails is missing from the map.
  Future<Map<String, String>> signedUrls(List<String> paths, {Duration expiresIn = const Duration(hours: 1)});
}
