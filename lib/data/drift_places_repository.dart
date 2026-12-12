import 'dart:convert';

import 'package:drift/drift.dart';

import 'db/app_db.dart';
import 'place_status.dart';
import 'places_repository.dart';
import 'stats.dart';

class DriftPlacesRepository implements PlacesRepository {
  DriftPlacesRepository(this._db, {DateTime Function()? now}) : _now = now ?? (() => DateTime.now().toUtc());

  final AppDb _db;
  final DateTime Function() _now;

  static const _counted = {PlaceStatus.been, PlaceStatus.lived};

  /// Rejects an unknown country id, but only when the countries table is filled.
  Future<void> _checkCountry(String countryId) async {
    final known = await (_db.select(_db.countries)..where((c) => c.iso3.equals(countryId))).getSingleOrNull();
    if (known != null) return;
    final any = await (_db.select(_db.countries)..limit(1)).get();
    if (any.isNotEmpty) throw ArgumentError('unknown country id');
  }

  @override
  Future<void> setStatus(String countryId, PlaceStatus s, {int? year, int? visits, String? notes}) async {
    if (s == PlaceStatus.unmarked) return clear(countryId);
    final now = _now();
    if (year != null && (year < 1900 || year > now.toUtc().year + 1)) throw ArgumentError('year is out of range');
    if (visits != null && (visits < 0 || visits > 100000)) throw ArgumentError('visits is out of range');
    if (notes != null && notes.length > 20000) throw ArgumentError('notes is too long');
    await _checkCountry(countryId);
    final id = 'place:$countryId';
    await _db.transaction(() async {
      final old = await (_db.select(_db.places)..where((p) => p.id.equals(id))).getSingleOrNull();
      final t = _after(now, old);
      if (old != null && old.deletedAt == null) {
        // Live row: write only what the caller passes. Year, notes and visits stay.
        await (_db.update(_db.places)..where((p) => p.id.equals(id))).write(PlacesCompanion(
          status: Value(s),
          year: year == null ? const Value.absent() : Value(year),
          visitCount: visits == null ? const Value.absent() : Value(visits),
          notes: notes == null ? const Value.absent() : Value(notes),
          updatedAt: Value(t),
          dirty: const Value(true),
        ));
        return;
      }
      // New row, or a tombstone (the user deleted the old details): start fresh, keep created_at.
      await _db.into(_db.places).insert(
            PlacesCompanion(
              id: Value(id),
              countryId: Value(countryId),
              status: Value(s),
              year: Value(year),
              visitCount: Value(visits ?? 1),
              notes: Value(notes),
              createdAt: Value(old?.createdAt ?? t),
              updatedAt: Value(t),
              deletedAt: const Value(null),
              dirty: const Value(true),
            ),
            mode: InsertMode.insertOrReplace,
          );
    });
  }

  /// A local write must be newer than the row it changes, also when a pull brought a future time
  /// from another phone's clock: else the server drops the edit (sync rule: newer updated_at wins).
  static DateTime _after(DateTime now, Place? old) {
    final next = old?.updatedAt.add(const Duration(milliseconds: 1));
    return next != null && next.isAfter(now) ? next : now;
  }

  @override
  Future<void> clear(String countryId) => _db.transaction(() async {
        final id = 'place:$countryId';
        final old = await (_db.select(_db.places)..where((p) => p.id.equals(id) & p.deletedAt.isNull())).getSingleOrNull();
        if (old == null) return;
        final t = _after(_now(), old);
        await (_db.update(_db.places)..where((p) => p.id.equals(id)))
            .write(PlacesCompanion(deletedAt: Value(t), updatedAt: Value(t), dirty: const Value(true)));
      });

  @override
  Future<Place?> get(String countryId) =>
      (_db.select(_db.places)..where((p) => p.id.equals('place:$countryId') & p.deletedAt.isNull())).getSingleOrNull();

  Future<List<Place>> _live() =>
      (_db.select(_db.places)..where((p) => p.deletedAt.isNull())..orderBy([(p) => OrderingTerm.asc(p.id)])).get();

  @override
  Future<List<Place>> list() => _live();

  @override
  Stream<Map<String, PlaceStatus>> watchStatuses() =>
      (_db.select(_db.places)..where((p) => p.deletedAt.isNull())).watch().map((rows) => {
            for (final p in rows) p.countryId: p.status,
          });

  @override
  Stream<Stats> watchStats({bool includeTerritories = false}) {
    final q = _db.select(_db.places).join([innerJoin(_db.countries, _db.countries.iso3.equalsExp(_db.places.countryId))])
      ..where(_db.places.deletedAt.isNull());
    bool inTotal(Country c) => includeTerritories ? c.continent != 'Antarctica' : c.countsByDefault;
    return q.watch().asyncMap((rows) async {
      final seen = <Country>[
        for (final r in rows)
          if (_counted.contains(r.readTable(_db.places).status) && inTotal(r.readTable(_db.countries)))
            r.readTable(_db.countries),
      ];
      final total = (await _db.select(_db.countries).get()).where(inTotal).length;
      return Stats(countries: seen.length, total: total, continents: seen.map((c) => c.continent).toSet().length);
    });
  }

  @override
  Future<void> setAreaStatus(String areaId, String countryId, PlaceStatus s) async {
    if (s == PlaceStatus.unmarked) return clearArea(areaId);
    await _checkCountry(countryId);
    final c = AreaMarksCompanion(
      id: Value('mark:$areaId'),
      areaId: Value(areaId),
      countryId: Value(countryId),
      status: Value(s),
      updatedAt: Value(_now()),
      deletedAt: const Value(null),
      dirty: const Value(true),
    );
    await _db.into(_db.areaMarks).insert(c, onConflict: DoUpdate((_) => c));
  }

  @override
  Future<void> clearArea(String areaId) {
    final t = _now();
    return (_db.update(_db.areaMarks)..where((m) => m.id.equals('mark:$areaId') & m.deletedAt.isNull()))
        .write(AreaMarksCompanion(deletedAt: Value(t), updatedAt: Value(t), dirty: const Value(true)));
  }

  @override
  Stream<Map<String, PlaceStatus>> watchAreaStatuses(String countryId) =>
      (_db.select(_db.areaMarks)..where((m) => m.countryId.equals(countryId) & m.deletedAt.isNull()))
          .watch()
          .map((rows) => {for (final m in rows) m.areaId: m.status});

  @override
  Future<RemapResult> remapAreaIds(Map<String, String> legacyToNew) => _db.transaction(() async {
        // All pairs use the original ids at the same time. Rows are deleted, then inserted, so
        // chains and swaps cannot clash on the primary key.
        final pairs = {for (final e in legacyToNew.entries) if (e.key != e.value) e.key: e.value};
        final ids = {for (final e in pairs.entries) ...['mark:${e.key}', 'mark:${e.value}']}.toList();
        final rows = <String, AreaMark>{};
        for (var i = 0; i < ids.length; i += 5000) {
          final chunk = ids.sublist(i, i + 5000 > ids.length ? ids.length : i + 5000);
          for (final r in await (_db.select(_db.areaMarks)..where((m) => m.id.isIn(chunk))).get()) {
            rows[r.id] = r;
          }
        }
        final missing = <String>[];
        final movers = <String, String>{}; // old area id -> new area id
        final claimed = <String>{};
        final clash = <String>[];
        for (final e in pairs.entries) {
          if (!rows.containsKey('mark:${e.key}')) {
            missing.add(e.key);
          } else if (!claimed.add(e.value)) {
            clash.add(e.key); // two old ids want the same new id: the first wins
          } else {
            movers[e.key] = e.value;
          }
        }
        // A live row at the target blocks the pair, unless that row moves away itself.
        for (var changed = true; changed;) {
          changed = false;
          for (final e in movers.entries.toList()) {
            final t = rows['mark:${e.value}'];
            if (t != null && t.deletedAt == null && !movers.containsKey(e.value)) {
              movers.remove(e.key);
              clash.add(e.key);
              changed = true;
            }
          }
        }
        final t = _now();
        final drop = <String>{
          for (final e in movers.entries) ...['mark:${e.key}', if (rows.containsKey('mark:${e.value}')) 'mark:${e.value}'],
        };
        await _db.batch((b) {
          b.deleteWhere(_db.areaMarks, (m) => m.id.isIn(drop));
          b.insertAll(_db.areaMarks, [
            for (final e in movers.entries)
              AreaMarksCompanion.insert(
                id: 'mark:${e.value}',
                areaId: e.value,
                countryId: rows['mark:${e.key}']!.countryId,
                status: rows['mark:${e.key}']!.status,
                updatedAt: t,
                deletedAt: Value(rows['mark:${e.key}']!.deletedAt),
                dirty: const Value(true),
              ),
          ]);
        });
        return RemapResult(remapped: movers.length, skippedTargetExists: clash, skippedMissing: missing);
      });

  @override
  Future<String> exportJson() async {
    final marks = await (_db.select(_db.areaMarks)..where((m) => m.deletedAt.isNull())).get();
    return jsonEncode({
      'places': [
        for (final p in await _live())
          {
            'id': p.id,
            'country_id': p.countryId,
            'status': p.status.name,
            'year': p.year,
            'visit_count': p.visitCount,
            'notes': p.notes,
            'created_at': p.createdAt.toIso8601String(),
            'updated_at': p.updatedAt.toIso8601String(),
          },
      ],
      'area_marks': [
        for (final m in marks)
          {
            'id': m.id,
            'area_id': m.areaId,
            'country_id': m.countryId,
            'status': m.status.name,
            'updated_at': m.updatedAt.toIso8601String(),
          },
      ],
    });
  }

  @override
  Future<void> deleteAll() => _db.transaction(() async {
        // Signed in (T-011): dirty tombstones, so the delete reaches the server. Guest: remove the rows.
        // Key text = SyncService.ownerKey (lib/data does not import lib/sync).
        final owned = await (_db.select(_db.meta)..where((m) => m.key.equals('owner_user_id'))).getSingleOrNull();
        if (owned != null) {
          final t = _now();
          final ms = t.toUtc().millisecondsSinceEpoch;
          // Per row: updated_at = max(now, old + 1 ms), as in _after.
          await _db.customUpdate(
            'UPDATE places SET deleted_at = ?1, updated_at = MAX(?1, updated_at + 1), dirty = 1 WHERE deleted_at IS NULL',
            variables: [Variable.withInt(ms)],
            updates: {_db.places},
            updateKind: UpdateKind.update,
          );
          await (_db.update(_db.areaMarks)..where((m) => m.deletedAt.isNull()))
              .write(AreaMarksCompanion(deletedAt: Value(t), updatedAt: Value(t), dirty: const Value(true)));
          // T-034: climbs + wishlist sync too, so tombstone them the same way.
          for (final table in <TableInfo>[_db.climbs, _db.wishlist]) {
            await _db.customUpdate(
              'UPDATE ${table.actualTableName} SET deleted_at = ?1, updated_at = MAX(?1, updated_at + 1), dirty = 1 WHERE deleted_at IS NULL',
              variables: [Variable.withInt(ms)],
              updates: {table},
              updateKind: UpdateKind.update,
            );
          }
        } else {
          await _db.delete(_db.places).go();
          await _db.delete(_db.areaMarks).go();
          await _db.delete(_db.climbs).go();
          await _db.delete(_db.wishlist).go();
        }
        // Reset the back-up prompt. guest_id and schema_version stay.
        await (_db.delete(_db.meta)..where((m) => m.key.isIn(['entries_at_dismiss', 'backup_prompt_dismissed_at']))).go();
      });

  @override
  Future<List<Place>> dirtyRows() => (_db.select(_db.places)..where((p) => p.dirty.equals(true))).get();

  @override
  Future<List<AreaMark>> dirtyAreaMarks() => (_db.select(_db.areaMarks)
        ..where((m) => m.dirty.equals(true))
        ..orderBy([(m) => OrderingTerm.asc(m.updatedAt), (m) => OrderingTerm.asc(m.id)]))
      .get();

  @override
  Future<void> markSynced(List<String> ids, DateTime upTo) => _db.transaction(() async {
        final ms = upTo.toUtc().millisecondsSinceEpoch;
        await (_db.update(_db.places)..where((p) => p.id.isIn(ids) & p.updatedAt.isSmallerOrEqualValue(ms)))
            .write(const PlacesCompanion(dirty: Value(false)));
        await (_db.update(_db.areaMarks)..where((m) => m.id.isIn(ids) & m.updatedAt.isSmallerOrEqualValue(ms)))
            .write(const AreaMarksCompanion(dirty: Value(false)));
      });
}
