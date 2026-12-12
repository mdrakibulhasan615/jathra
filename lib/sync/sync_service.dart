import 'package:drift/drift.dart';

import '../data/db/app_db.dart';
import '../data/places_repository.dart';
import 'remote_store.dart';

/// The phone holds rows of another account. Push and pull nothing; ask the user.
class OwnerMismatch implements Exception {
  const OwnerMismatch();
}

/// Offline-first sync of places, climbs and the peak wishlist (NFR-01). Area marks have no server table yet: they stay local.
class SyncService {
  SyncService(this._repo, this._remote, this._db, {this.sessionUid});

  final PlacesRepository _repo;
  final RemoteStore _remote;
  final AppDb _db;

  /// The live session uid. Null: no check (tests without auth).
  final String? Function()? sessionUid;

  void _checkSession(String userId) {
    final live = sessionUid;
    if (live != null && live() != userId) throw const SessionChanged();
  }

  /// Meta key: the uid that owns the local rows.
  static const ownerKey = 'owner_user_id';

  /// Meta key: max server_updated_at pulled (ISO 8601, UTC).
  static const cursorKey = 'sync_cursor';
  static const climbsCursorKey = 'sync_cursor_climbs';
  static const wishlistCursorKey = 'sync_cursor_wishlist';
  static const _cursorKeys = [cursorKey, climbsCursorKey, wishlistCursorKey];

  static const pageSize = 500;

  /// Late commits can get an older server time than the cursor: pull this much again.
  static const overlap = Duration(minutes: 2);

  Future<String?> _get(String key) async =>
      (await (_db.select(_db.meta)..where((m) => m.key.equals(key))).getSingleOrNull())?.value;

  Future<void> _set(String key, String value) =>
      _db.into(_db.meta).insertOnConflictUpdate(MetaCompanion.insert(key: key, value: value));

  /// The uid that owns the local rows, or null (guest rows).
  Future<String?> owner() => _get(ownerKey);

  /// 1) Owner: null -> [userId] (guest data moves once). Other uid with local rows -> [OwnerMismatch].
  /// 2) Push dirty rows. 3) Pull pages from the cursor. A remote error goes to the caller; dirty rows stay dirty.
  /// The live session must stay [userId] (else [SessionChanged]): rows never go to or come from another account.
  Future<void> syncNow(String userId) async {
    _checkSession(userId);
    if (_remote case final UserBound r) r.bindUser(userId);
    await _claim(userId);
    await _push(userId);
    await _pushClimbs(userId);
    await _pushWishlist(userId);
    await _pull(userId, cursorKey, _remote.pullSince, (r) => r.serverUpdatedAt, _apply);
    await _pull(userId, climbsCursorKey, _remote.pullClimbsSince, (r) => r.serverUpdatedAt, _applyClimbs);
    await _pull(userId, wishlistCursorKey, _remote.pullWishlistSince, (r) => r.serverUpdatedAt, _applyWishlist);
  }

  Future<void> _claim(String userId) => _db.transaction(() async {
        final owner = await _get(ownerKey);
        if (owner == userId) return;
        if (owner != null) {
          final places = await (_db.select(_db.places)..limit(1)).get();
          final marks = await (_db.select(_db.areaMarks)..limit(1)).get();
          final climbs = await (_db.select(_db.climbs)..limit(1)).get();
          final wishes = await (_db.select(_db.wishlist)..limit(1)).get();
          if (places.isNotEmpty || marks.isNotEmpty || climbs.isNotEmpty || wishes.isNotEmpty) {
            throw const OwnerMismatch();
          }
          await (_db.delete(_db.meta)..where((m) => m.key.isIn(_cursorKeys))).go(); // the old account's cursors
        }
        await _set(ownerKey, userId);
      });

  Future<void> _push(String userId) async {
    final dirty = await _repo.dirtyRows();
    if (dirty.isEmpty) return;
    _checkSession(userId);
    await _remote.upsertPlaces([
      for (final p in dirty)
        RemotePlace(
          id: p.id,
          countryId: p.countryId,
          status: p.status,
          year: p.year,
          visitCount: p.visitCount,
          notes: p.notes,
          createdAt: p.createdAt,
          updatedAt: p.updatedAt,
          deletedAt: p.deletedAt,
        ),
    ]);
    // A row edited during the push has a newer updated_at: it stays dirty.
    final upTo = dirty.map((p) => p.updatedAt).reduce((a, b) => a.isAfter(b) ? a : b);
    await _repo.markSynced([for (final p in dirty) p.id], upTo);
  }

  Future<void> _pushClimbs(String userId) async {
    final dirty = await (_db.select(_db.climbs)..where((c) => c.dirty)).get();
    if (dirty.isEmpty) return;
    _checkSession(userId);
    await _remote.upsertClimbs([
      for (final c in dirty)
        RemoteClimb(
          id: c.id,
          peakId: c.peakId,
          year: c.year,
          month: c.month,
          day: c.day,
          route: c.route,
          partners: c.partners,
          notes: c.notes,
          createdAt: c.createdAt,
          updatedAt: c.updatedAt,
          deletedAt: c.deletedAt,
        ),
    ]);
    // A row edited during the push has a newer updated_at: it stays dirty.
    final upTo = _maxTime(dirty.map((c) => c.updatedAt));
    await (_db.update(_db.climbs)
          ..where((c) => c.id.isIn([for (final c in dirty) c.id]) & c.updatedAt.isSmallerOrEqualValue(upTo)))
        .write(const ClimbsCompanion(dirty: Value(false)));
  }

  Future<void> _pushWishlist(String userId) async {
    final dirty = await (_db.select(_db.wishlist)..where((w) => w.dirty)).get();
    if (dirty.isEmpty) return;
    _checkSession(userId);
    await _remote.upsertWishlist([
      for (final w in dirty)
        RemoteWish(peakId: w.peakId, createdAt: w.createdAt, updatedAt: w.updatedAt, deletedAt: w.deletedAt),
    ]);
    final upTo = _maxTime(dirty.map((w) => w.updatedAt));
    await (_db.update(_db.wishlist)
          ..where((w) => w.peakId.isIn([for (final w in dirty) w.peakId]) & w.updatedAt.isSmallerOrEqualValue(upTo)))
        .write(const WishlistCompanion(dirty: Value(false)));
  }

  /// Max time as UTC ms (the column form of [UtcMsConverter]).
  static int _maxTime(Iterable<DateTime> ts) =>
      ts.map((t) => t.toUtc().millisecondsSinceEpoch).reduce((a, b) => a > b ? a : b);

  /// Pages of rows newer than the cursor at [key]; each page applied, then the cursor moves.
  Future<void> _pull<R>(
    String userId,
    String key,
    Future<List<R>> Function(DateTime? since, {int limit}) fetch,
    DateTime? Function(R row) serverAt,
    Future<void> Function(List<R> rows) apply,
  ) async {
    final stored = DateTime.tryParse(await _get(key) ?? '');
    var since = stored?.subtract(overlap);
    var max = stored;
    while (true) {
      final page = await fetch(since, limit: pageSize);
      if (page.isEmpty) break;
      _checkSession(userId);
      await apply(page);
      since = serverAt(page.last);
      for (final r in page) {
        final s = serverAt(r);
        if (s != null && (max == null || s.isAfter(max))) max = s;
      }
      if (max != null) await _set(key, max.toUtc().toIso8601String());
      if (page.length < pageSize || since == null) break;
    }
  }

  /// Last write wins on updated_at; the server wins a tie. A newer dirty local row stays.
  Future<void> _apply(List<RemotePlace> rows) => _db.transaction(() async {
        final ids = [for (final r in rows) r.id];
        final local = {
          for (final p in await (_db.select(_db.places)..where((p) => p.id.isIn(ids))).get()) p.id: p,
        };
        await _db.batch((b) {
          for (final r in rows) {
            final l = local[r.id];
            if (l != null && l.dirty && l.updatedAt.isAfter(r.updatedAt)) continue;
            // Same row as the server (our own push coming back): skip the write.
            if (l != null && !l.dirty && l.updatedAt == r.updatedAt && l.deletedAt == r.deletedAt) continue;
            b.insert(
              _db.places,
              PlacesCompanion.insert(
                id: r.id,
                countryId: r.countryId,
                status: r.status,
                year: Value(r.year),
                visitCount: Value(r.visitCount ?? 1),
                notes: Value(r.notes),
                createdAt: r.createdAt,
                updatedAt: r.updatedAt,
                deletedAt: Value(r.deletedAt),
                dirty: const Value(false),
              ),
              mode: InsertMode.insertOrReplace,
            );
          }
        });
      });

  Future<void> _applyClimbs(List<RemoteClimb> rows) => _db.transaction(() async {
        final local = {
          for (final c in await (_db.select(_db.climbs)..where((c) => c.id.isIn([for (final r in rows) r.id]))).get())
            c.id: c,
        };
        await _db.batch((b) {
          for (final r in rows) {
            final l = local[r.id];
            if (l != null && l.dirty && l.updatedAt.isAfter(r.updatedAt)) continue;
            if (l != null && !l.dirty && l.updatedAt == r.updatedAt && l.deletedAt == r.deletedAt) continue;
            b.insert(
              _db.climbs,
              Climb(
                id: r.id,
                peakId: r.peakId,
                year: r.year,
                month: r.month,
                day: r.day,
                route: r.route,
                partners: r.partners,
                notes: r.notes,
                createdAt: r.createdAt,
                updatedAt: r.updatedAt,
                deletedAt: r.deletedAt,
                dirty: false,
              ),
              mode: InsertMode.insertOrReplace,
            );
          }
        });
      });

  Future<void> _applyWishlist(List<RemoteWish> rows) => _db.transaction(() async {
        final local = {
          for (final w in await (_db.select(_db.wishlist)..where((w) => w.peakId.isIn([for (final r in rows) r.peakId])))
              .get())
            w.peakId: w,
        };
        await _db.batch((b) {
          for (final r in rows) {
            final l = local[r.peakId];
            if (l != null && l.dirty && l.updatedAt.isAfter(r.updatedAt)) continue;
            if (l != null && !l.dirty && l.updatedAt == r.updatedAt && l.deletedAt == r.deletedAt) continue;
            b.insert(
              _db.wishlist,
              WishlistEntry(
                peakId: r.peakId,
                createdAt: r.createdAt,
                updatedAt: r.updatedAt,
                deletedAt: r.deletedAt,
                dirty: false,
              ),
              mode: InsertMode.insertOrReplace,
            );
          }
        });
      });

  /// Place, climb and wishlist rows not on the server yet, tombstones included (the sign-out warning).
  Future<int> unsyncedCount() async =>
      (await _repo.dirtyRows()).length +
      (await (_db.select(_db.climbs)..where((c) => c.dirty)).get()).length +
      (await (_db.select(_db.wishlist)..where((w) => w.dirty)).get()).length;

  Future<bool> hasUnsynced() async => await unsyncedCount() > 0;

  /// Sign-out: delete places, area marks, climbs, wishlist, owner and cursors. guest_id, settings and peaks stay.
  Future<void> clearLocal() => _db.transaction(() async {
        await _db.delete(_db.places).go();
        await _db.delete(_db.areaMarks).go();
        await _db.delete(_db.climbs).go();
        await _db.delete(_db.wishlist).go();
        await (_db.delete(_db.meta)..where((m) => m.key.isIn([ownerKey, ..._cursorKeys]))).go();
      });
}
