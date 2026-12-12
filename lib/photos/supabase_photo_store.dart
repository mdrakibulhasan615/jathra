// T-012 real photo store: public.photos rows + private bucket 'photos'. Signed URLs only (never public URLs).
// Log only with safeError; never a path, a URL or a server message.
import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../app/safe_error.dart';
import 'photo_store.dart';

class SupabasePhotoStore implements PhotoStore {
  SupabasePhotoStore(this._client);
  final SupabaseClient _client;

  static const _timeout = Duration(seconds: 30);
  static const _cols = 'id,place_id,path,thumb_path,bytes,width,height,caption,created_at,climb_id,visibility';
  static const _jpeg = FileOptions(contentType: 'image/jpeg', upsert: false);

  StorageFileApi get _bucket => _client.storage.from('photos');

  /// Maps server and network errors to the photo_store.dart errors.
  Future<T> _call<T>(Future<T> Function() f) async {
    try {
      return await f().timeout(_timeout);
    } on PostgrestException catch (e) {
      throw _mapPostgrest(e);
    } on StorageException catch (e) {
      // The storage client wraps transport errors with the runtime type as statusCode.
      if (int.tryParse(e.statusCode ?? '') == null) throw const PhotoOffline();
      rethrow;
    } on AuthException catch (e) {
      if (e is AuthRetryableFetchException) throw const PhotoOffline();
      rethrow;
    } on StateError {
      rethrow;
    } catch (_) {
      throw const PhotoOffline(); // socket, http client, timeout
    }
  }

  static Object _mapPostgrest(PostgrestException e) {
    if (e.code != 'P0001') return e;
    final limit = int.tryParse(e.hint ?? '') ?? 0;
    return switch (e.message) {
      'photo_limit_total' => PhotoLimitReached(PhotoLimitKind.total, limit),
      'photo_limit_place' => PhotoLimitReached(PhotoLimitKind.place, limit),
      'photo_too_large' => const PhotoTooLarge(),
      _ => e,
    };
  }

  String get _uid => _client.auth.currentUser?.id ?? (throw StateError('signed out'));

  static Photo _row(Map<String, dynamic> r) => Photo(
        id: r['id'] as String,
        placeId: r['place_id'] as String,
        path: r['path'] as String,
        thumbPath: r['thumb_path'] as String,
        bytes: r['bytes'] as int,
        width: r['width'] as int,
        height: r['height'] as int,
        caption: r['caption'] as String?,
        climbId: r['climb_id'] as String?,
        visibility: PhotoVisibility.values.byName(r['visibility'] as String),
        createdAt: DateTime.parse(r['created_at'] as String),
      );

  @override
  Future<PhotoLimits> limits() => _call(() async {
        // RLS: only the own entitlement row is visible. Expired or missing -> 'free' (same rule as the trigger).
        final ent = await _client.from('entitlements').select('plan,expires_at').maybeSingle();
        final expires = DateTime.tryParse(ent?['expires_at'] as String? ?? '');
        final live = ent != null && (expires == null || expires.isAfter(DateTime.now()));
        final plan = live ? ent['plan'] as String : 'free';
        final l = await _client.from('plan_limits').select('photos_total,photos_per_place,max_photo_bytes').eq('plan', plan).single();
        return PhotoLimits(
          total: l['photos_total'] as int,
          perPlace: l['photos_per_place'] as int,
          maxBytes: l['max_photo_bytes'] as int,
        );
      });

  @override
  Future<List<Photo>> list(String placeId) => _call(() async {
        // Own rows: RLS also lets friends' shared rows through.
        final rows = await _client.from('photos').select(_cols).eq('user_id', _uid).eq('place_id', placeId).order('created_at').order('id');
        return [for (final r in rows) _row(r)];
      });

  @override
  Future<List<Photo>> listAll() => _call(() async {
        final rows = await _client.from('photos').select(_cols).eq('user_id', _uid).order('created_at').order('id');
        return [for (final r in rows) _row(r)];
      });

  @override
  Future<List<Photo>> listShared(String ownerId) => _call(() async {
        final rows = await _client
            .from('photos')
            .select(_cols)
            .eq('user_id', ownerId)
            .eq('visibility', PhotoVisibility.friends.name)
            .order('created_at')
            .order('id');
        return [for (final r in rows) _row(r)];
      });

  @override
  Future<void> setVisibility(Photo photo, PhotoVisibility visibility) async {
    final rows = await _call(
        () => _client.from('photos').update({'visibility': visibility.name}).eq('id', photo.id).select('id'));
    // 0 rows = no such own photo: PostgREST reports success. Outside _call, as in delete.
    if (rows.isEmpty) throw const PhotoUploadFailed();
  }

  @override
  Future<Photo> add(String placeId, {required Uint8List full, required Uint8List thumb, required int width, required int height, String? climbId}) async {
    final uid = _uid;
    final id = const Uuid().v4();
    final path = '$uid/$id.jpg', thumbPath = '$uid/${id}_t.jpg';
    final photo = await _call(() async => _row(await _client
        .from('photos')
        .insert({
          'id': id,
          'place_id': placeId,
          'path': path,
          'thumb_path': thumbPath,
          'bytes': full.length,
          'thumb_bytes': thumb.length,
          'width': width,
          'height': height,
          'climb_id': climbId,
        })
        .select(_cols)
        .single()));
    try {
      await _call(() => _bucket.uploadBinary(thumbPath, thumb, fileOptions: _jpeg));
      await _call(() => _bucket.uploadBinary(path, full, fileOptions: _jpeg));
      return photo;
    } catch (e) {
      debugPrint('Photo upload failed: ${safeError(e)}');
      // Roll back: objects first (the row delete policy needs them gone), then the row. Best effort.
      // Both paths: an upload may land on the server after a client timeout.
      try {
        await _call(() => _bucket.remove([thumbPath, path]));
        await _call(() => _client.from('photos').delete().eq('id', id));
      } catch (e2) {
        debugPrint('Photo rollback failed: ${safeError(e2)}');
      }
      if (e is PhotoOffline) rethrow;
      throw const PhotoUploadFailed();
    }
  }

  @override
  Future<void> delete(Photo photo) async {
    final rows = await _call(() async {
      await _bucket.remove([photo.path, photo.thumbPath]);
      return _client.from('photos').delete().eq('id', photo.id).select('id');
    });
    // 0 rows = RLS blocked it (objects still present): PostgREST reports success, so fail here.
    // Thrown outside _call: its catch-all would map it to PhotoOffline. Gallery shows "Delete failed".
    if (rows.isEmpty) throw const PhotoUploadFailed();
  }

  @override
  Future<Map<String, String>> signedUrls(List<String> paths, {Duration expiresIn = const Duration(hours: 1)}) =>
      paths.isEmpty
          ? Future.value(const {})
          : _call(() async => {
                for (final r in await _bucket.createSignedUrlsResult(paths, expiresIn.inSeconds))
                  if (r is SignedUrlSuccess) r.path: r.signedUrl,
              });
}
