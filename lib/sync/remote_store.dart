import '../data/place_status.dart';

/// One server row of `public.place_statuses` (the session user).
class RemotePlace {
  const RemotePlace({
    required this.id,
    required this.countryId,
    required this.status,
    this.year,
    this.visitCount,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    this.serverUpdatedAt,
  });

  final String id;
  final String countryId;
  final PlaceStatus status;
  final int? year;
  final int? visitCount;
  final String? notes;
  final DateTime createdAt;

  /// Client clock. The server keeps the newer one.
  final DateTime updatedAt;
  final DateTime? deletedAt;

  /// Server clock (set by the trigger). Null on rows the app sends.
  final DateTime? serverUpdatedAt;
}

/// One server row of `public.climbs` (the session user).
class RemoteClimb {
  const RemoteClimb({
    required this.id,
    required this.peakId,
    required this.year,
    this.month,
    this.day,
    this.route,
    this.partners,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    this.serverUpdatedAt,
  });

  final String id;
  final String peakId;
  final int year;
  final int? month;
  final int? day;
  final String? route;
  final String? partners;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final DateTime? serverUpdatedAt;
}

/// One server row of `public.peak_wishlist` (the session user).
class RemoteWish {
  const RemoteWish({
    required this.peakId,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    this.serverUpdatedAt,
  });

  final String peakId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final DateTime? serverUpdatedAt;
}

/// The server table, scoped to the signed-in user (RLS).
abstract interface class RemoteStore {
  /// Upsert on (user_id, id). The server drops a row that is not newer.
  Future<void> upsertPlaces(List<RemotePlace> rows);

  /// Rows with server_updated_at > [since] (all if null), oldest first, at most [limit].
  Future<List<RemotePlace>> pullSince(DateTime? since, {int limit = 500});

  /// Climbs: upsert on (user_id, id); pull like [pullSince].
  Future<void> upsertClimbs(List<RemoteClimb> rows);
  Future<List<RemoteClimb>> pullClimbsSince(DateTime? since, {int limit = 500});

  /// Peak wishlist: upsert on (user_id, peak_id); pull like [pullSince].
  Future<void> upsertWishlist(List<RemoteWish> rows);
  Future<List<RemoteWish>> pullWishlistSince(DateTime? since, {int limit = 500});
}

/// The remote store could not reach the server. Sync tries again later.
class SyncOffline implements Exception {
  const SyncOffline();
}

/// A store that writes and reads for one uid: [SyncService] binds the uid of `syncNow` before each run.
abstract interface class UserBound {
  void bindUser(String uid);
}

/// The live session is not the uid of this sync run. Nothing more is pushed or applied.
class SessionChanged implements Exception {
  const SessionChanged();
}
