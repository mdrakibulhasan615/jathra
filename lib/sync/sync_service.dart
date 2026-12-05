import 'package:drift/drift.dart';

import '../data/db/app_db.dart';
import '../data/places_repository.dart';
import 'remote_store.dart';

/// The phone holds rows of another account. Push and pull nothing; ask the user.
class OwnerMismatch implements Exception {
  const OwnerMismatch();
}

/// Offline-first sync of places (NFR-01). Area marks have no server table yet: they stay local.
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
    await _pull(userId);
  }

  Future<void> _claim(String userId) => _db.transaction(() async {
        final owner = await _get(ownerKey);
        if (owner == userId) return;
        if (owner != null) {
          final places = await (_db.select(_db.places)..limit(1)).get();
          final marks = await (_db.select(_db.areaMarks)..limit(1)).get();
          if (places.isNotEmpty || marks.isNotEmpty) throw const OwnerMismatch();
          await (_db.delete(_db.meta)..where((m) => m.key.equals(cursorKey))).go(); // the old account's cursor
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

  Future<void> _pull(String userId) async {
    final stored = DateTime.tryParse(await _get(cursorKey) ?? '');
    var since = stored?.subtract(overlap);
    var max = stored;
    while (true) {
      final page = await _remote.pullSince(since, limit: pageSize);
      if (page.isEmpty) break;
      _checkSession(userId);
      await _apply(page);
      since = page.last.serverUpdatedAt;
      for (final r in page) {
        final s = r.serverUpdatedAt;
        if (s != null && (max == null || s.isAfter(max))) max = s;
      }
      if (max != null) await _set(cursorKey, max.toUtc().toIso8601String());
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

  /// Any place row not on the server yet (the sign-out warning).
  Future<bool> hasUnsynced() async => (await _repo.dirtyRows()).isNotEmpty;

  /// Sign-out: delete places, area marks, owner and cursor. guest_id and settings stay.
  Future<void> clearLocal() => _db.transaction(() async {
        await _db.delete(_db.places).go();
        await _db.delete(_db.areaMarks).go();
        await (_db.delete(_db.meta)..where((m) => m.key.isIn([ownerKey, cursorKey]))).go();
      });
}
