import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import 'db/app_db.dart';
import 'peaks_ref.dart';

/// Rank scope of a peak list.
class PeakScope {
  const PeakScope.world() : key = 'world';
  const PeakScope.continent(String name) : key = 'continent:$name';
  const PeakScope.country(String iso3) : key = 'country:$iso3';

  /// Scope value in peak_ranks.
  final String key;
}

class RankedPeak {
  const RankedPeak(this.peak, this.rank);
  final Peak peak;
  final int rank;
}

class ChallengeProgress {
  const ChallengeProgress({required this.done, required this.total, required this.ticked, required this.complete});
  final int done;
  final int total;

  /// Climbed peak ids in the challenge.
  final List<String> ticked;
  final bool complete;
}

/// Summit stats from live climbs. [highest] is null with no climbs.
class SummitStats {
  const SummitStats({required this.summits, required this.climbs, this.highest});

  /// Distinct climbed peaks.
  final int summits;

  /// Live climbs (a peak climbed twice counts twice).
  final int climbs;

  /// Tallest climbed peak (ties: name A-Z).
  final Peak? highest;
}

abstract class PeaksRepository {
  Future<SummitStats> climbStats();
  Future<List<RankedPeak>> rankedPeaks(PeakScope scope, {int? minHeight, int? maxHeight, String? range});
  Future<List<Peak>> searchByName(String query);
  Future<Climb> addClimb(String peakId,
      {required int year, int? month, int? day, String? route, String? partners, String? notes});
  /// Replaces the editable fields of a live climb (null clears). Unknown or deleted id -> ArgumentError.
  Future<void> updateClimb(String id,
      {required int year, int? month, int? day, String? route, String? partners, String? notes});
  Future<void> deleteClimb(String id);
  Future<List<Climb>> climbsFor(String peakId);
  Future<void> addToWishlist(String peakId);
  Future<void> removeFromWishlist(String peakId);
  Future<bool> isWishlisted(String peakId);
  Future<List<String>> wishlist();
  Future<ChallengeProgress> challengeProgress(String id);

  /// Peak ids with at least one live climb.
  Future<Set<String>> climbedPeakIds();

  /// Peak id -> ISO3 codes of its countries (from the country rank scopes).
  Future<Map<String, List<String>>> peakCountries();

  /// Every peak id of a challenge, list order, no duplicates (versions: union). Unknown id -> ArgumentError.
  Future<List<String>> challengePeakIds(String id);

  /// Peaks for [ids], in input order; unknown ids are left out.
  Future<List<Peak>> peaksByIds(List<String> ids);
}

class DriftPeaksRepository implements PeaksRepository {
  DriftPeaksRepository(this._db, {DateTime Function()? now}) : _now = now ?? (() => DateTime.now().toUtc());

  final AppDb _db;
  final DateTime Function() _now;

  /// UTF-16 units <= 2000 implies code points <= 2000, so the server char_length(notes) <= 2000 never rejects it.
  static const maxNotes = 2000;

  /// Same limits as the server CHECKs on public.climbs (UTF-16 units >= code points, so the app check is never looser).
  static const maxRoute = 200;
  static const maxPartners = 300;

  /// A local write must be newer than the row it changes (sync rule: newer updated_at wins).
  static DateTime _after(DateTime now, DateTime? old) {
    final next = old?.add(const Duration(milliseconds: 1));
    return next != null && next.isAfter(now) ? next : now;
  }

  Future<void> _checkPeak(String peakId) async {
    final p = await (_db.select(_db.peaks)..where((p) => p.id.equals(peakId))).getSingleOrNull();
    if (p == null) throw ArgumentError('unknown peak id');
  }

  @override
  Future<List<RankedPeak>> rankedPeaks(PeakScope scope, {int? minHeight, int? maxHeight, String? range}) async {
    final p = _db.peaks, r = _db.peakRanks;
    var where = r.scope.equals(scope.key);
    if (minHeight != null) where &= p.height.isBiggerOrEqualValue(minHeight);
    if (maxHeight != null) where &= p.height.isSmallerOrEqualValue(maxHeight);
    if (range != null) where &= p.range.equals(range);
    final q = _db.select(p).join([innerJoin(r, r.peakId.equalsExp(p.id))])
      ..where(where)
      ..orderBy([
        OrderingTerm.asc(r.rank),
        OrderingTerm(expression: p.prominence, mode: OrderingMode.desc, nulls: NullsOrder.last),
        OrderingTerm.asc(p.name),
      ]);
    return [for (final row in await q.get()) RankedPeak(row.readTable(p), row.readTable(r).rank)];
  }

  @override
  Future<List<Peak>> searchByName(String query) => (_db.select(_db.peaks)
        // instr on lower() of both sides: plain substring, no LIKE wildcards. SQLite lower() folds ASCII only.
        ..where((p) => FunctionCallExpression<int>('instr', [p.name.lower(), Variable<String>(query).lower()])
            .isBiggerThanValue(0))
        ..orderBy([(p) => OrderingTerm.desc(p.height), (p) => OrderingTerm.asc(p.name)]))
      .get();

  @override
  Future<Climb> addClimb(String peakId,
      {required int year, int? month, int? day, String? route, String? partners, String? notes}) async {
    final now = _now();
    _checkClimb(now, year, month, day, route, partners, notes);
    await _checkPeak(peakId);
    return _db.transaction(() async {
      final first = await (_db.select(_db.climbs)
            ..where((c) => c.peakId.equals(peakId) & c.deletedAt.isNull())
            ..limit(1))
          .getSingleOrNull() == null;
      final climb = Climb(
        id: const Uuid().v4(),
        peakId: peakId,
        year: year,
        month: month,
        day: day,
        route: route,
        partners: partners,
        notes: notes,
        createdAt: now,
        updatedAt: now,
        dirty: true,
      );
      await _db.into(_db.climbs).insert(climb);
      // First climb of a peak ends its wishlist entry. Later wishlist adds stay (CEO decision T-033).
      if (first) await _removeWish(peakId, now);
      return climb;
    });
  }

  static void _checkClimb(DateTime now, int year, int? month, int? day, String? route, String? partners, String? notes) {
    if (year < 1900 || year > now.toUtc().year + 1) throw ArgumentError('year is out of range');
    if (month != null && (month < 1 || month > 12)) throw ArgumentError('month is out of range');
    if (day != null && (month == null || day < 1 || day > 31)) throw ArgumentError('day is out of range');
    if (notes != null && notes.length > maxNotes) throw ArgumentError('notes is too long');
    if (route != null && route.length > maxRoute) throw ArgumentError('route is too long');
    if (partners != null && partners.length > maxPartners) throw ArgumentError('partners is too long');
  }

  @override
  Future<void> updateClimb(String id,
      {required int year, int? month, int? day, String? route, String? partners, String? notes}) async {
    final now = _now();
    _checkClimb(now, year, month, day, route, partners, notes);
    await _db.transaction(() async {
      final old = await (_db.select(_db.climbs)..where((c) => c.id.equals(id) & c.deletedAt.isNull()))
          .getSingleOrNull();
      if (old == null) throw ArgumentError('unknown climb id');
      await (_db.update(_db.climbs)..where((c) => c.id.equals(id))).write(ClimbsCompanion(
        year: Value(year),
        month: Value(month),
        day: Value(day),
        route: Value(route),
        partners: Value(partners),
        notes: Value(notes),
        updatedAt: Value(_after(now, old.updatedAt)),
        dirty: const Value(true),
      ));
    });
  }

  @override
  Future<void> deleteClimb(String id) => _db.transaction(() async {
        final old = await (_db.select(_db.climbs)..where((c) => c.id.equals(id) & c.deletedAt.isNull()))
            .getSingleOrNull();
        if (old == null) return;
        final t = _after(_now(), old.updatedAt);
        await (_db.update(_db.climbs)..where((c) => c.id.equals(id)))
            .write(ClimbsCompanion(deletedAt: Value(t), updatedAt: Value(t), dirty: const Value(true)));
      });

  @override
  Future<List<Climb>> climbsFor(String peakId) => (_db.select(_db.climbs)
        ..where((c) => c.peakId.equals(peakId) & c.deletedAt.isNull())
        ..orderBy([
          (c) => OrderingTerm.desc(c.year),
          (c) => OrderingTerm(expression: c.month, mode: OrderingMode.desc, nulls: NullsOrder.last),
          (c) => OrderingTerm(expression: c.day, mode: OrderingMode.desc, nulls: NullsOrder.last),
        ]))
      .get();

  Future<WishlistEntry?> _wish(String peakId) =>
      (_db.select(_db.wishlist)..where((w) => w.peakId.equals(peakId))).getSingleOrNull();

  @override
  Future<void> addToWishlist(String peakId) async {
    await _checkPeak(peakId);
    await _db.transaction(() async {
      final old = await _wish(peakId);
      if (old != null && old.deletedAt == null) return;
      final t = _after(_now(), old?.updatedAt);
      await _db.into(_db.wishlist).insert(
            WishlistEntry(peakId: peakId, createdAt: old?.createdAt ?? t, updatedAt: t, dirty: true),
            mode: InsertMode.insertOrReplace,
          );
    });
  }

  @override
  Future<void> removeFromWishlist(String peakId) => _db.transaction(() => _removeWish(peakId, _now()));

  Future<void> _removeWish(String peakId, DateTime now) async {
    final old = await _wish(peakId);
    if (old == null || old.deletedAt != null) return;
    final t = _after(now, old.updatedAt);
    await (_db.update(_db.wishlist)..where((w) => w.peakId.equals(peakId)))
        .write(WishlistCompanion(deletedAt: Value(t), updatedAt: Value(t), dirty: const Value(true)));
  }

  @override
  Future<bool> isWishlisted(String peakId) async {
    final w = await _wish(peakId);
    return w != null && w.deletedAt == null;
  }

  @override
  Future<List<String>> wishlist() async => [
        for (final w in await (_db.select(_db.wishlist)
              ..where((w) => w.deletedAt.isNull())
              ..orderBy([(w) => OrderingTerm.asc(w.createdAt)]))
            .get())
          w.peakId,
      ];

  Future<Object> _challenge(String id) async {
    final stored = await (_db.select(_db.meta)..where((m) => m.key.equals(PeaksRef.challengesKey))).getSingleOrNull();
    final all = stored == null ? const <String, Object?>{} : jsonDecode(stored.value) as Map<String, Object?>;
    return all[id] ?? (throw ArgumentError('unknown challenge id'));
  }

  @override
  Future<Set<String>> climbedPeakIds() async => {
        for (final c in await (_db.selectOnly(_db.climbs, distinct: true)
              ..addColumns([_db.climbs.peakId])
              ..where(_db.climbs.deletedAt.isNull()))
            .get())
          c.read(_db.climbs.peakId)!,
      };

  @override
  Future<SummitStats> climbStats() async {
    final rows = await (_db.select(_db.climbs)..where((c) => c.deletedAt.isNull())).get();
    final peaks = await peaksByIds([...{for (final c in rows) c.peakId}]);
    final top = peaks.isEmpty
        ? null
        : (peaks..sort((a, b) => a.height != b.height ? b.height.compareTo(a.height) : a.name.compareTo(b.name))).first;
    return SummitStats(summits: peaks.length, climbs: rows.length, highest: top);
  }

  @override
  Future<Map<String, List<String>>> peakCountries() async {
    final out = <String, List<String>>{};
    for (final r in await (_db.select(_db.peakRanks)..where((r) => r.scope.like('country:%'))).get()) {
      (out[r.peakId] ??= []).add(r.scope.substring('country:'.length));
    }
    return out;
  }

  @override
  Future<List<String>> challengePeakIds(String id) async {
    final def = await _challenge(id);
    if (def is List) return [...{...def.cast<String>()}];
    final map = def as Map<String, Object?>;
    return [
      ...{for (final v in map.values) ...(v is String ? [v] : (v! as List).cast<String>())},
    ];
  }

  @override
  Future<List<Peak>> peaksByIds(List<String> ids) async {
    if (ids.isEmpty) return const [];
    final byId = {for (final p in await (_db.select(_db.peaks)..where((p) => p.id.isIn(ids))).get()) p.id: p};
    return [for (final id in ids) ?byId[id]];
  }

  @override
  Future<ChallengeProgress> challengeProgress(String id) async {
    final def = await _challenge(id);
    final climbed = await climbedPeakIds();
    List<String> ticked(Iterable<String> ids) => [for (final p in {...ids}) if (climbed.contains(p)) p];
    if (def is List) {
      final t = ticked(def.cast<String>());
      return ChallengeProgress(done: t.length, total: def.length, ticked: t, complete: def.isNotEmpty && t.length == def.length);
    }
    final map = def as Map<String, Object?>;
    if (map.values.every((v) => v is String)) {
      // Country high points: one entry per country; one peak can count for two countries.
      final done = map.values.where(climbed.contains).length;
      return ChallengeProgress(
          done: done, total: map.length, ticked: ticked(map.values.cast<String>()), complete: map.isNotEmpty && done == map.length);
    }
    // Versions (Seven Summits: bass, messner): progress = best version.
    final versions = [for (final v in map.values) (v! as List).cast<String>()];
    final total = versions.map((v) => v.length).fold(0, (a, b) => a > b ? a : b);
    final done = versions.map((v) => ticked(v).length).fold(0, (a, b) => a > b ? a : b);
    return ChallengeProgress(
      done: done,
      total: total,
      ticked: ticked(versions.expand((v) => v)),
      complete: versions.any((v) => v.isNotEmpty && ticked(v).length == v.length),
    );
  }
}
