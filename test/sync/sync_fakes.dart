// T-011 shared fakes for sync and auth tests. No `main` (see LESSONS.md).
// API the Builder writes (package:summit_tracker/sync/sync.dart exports all of it):
//
//  class RemotePlace {           // one server row of public.place_statuses (the session user)
//    const RemotePlace({required String id, required String countryId, required PlaceStatus status,
//      int? year, int? visitCount, String? notes, required DateTime createdAt, required DateTime updatedAt,
//      DateTime? deletedAt, DateTime? serverUpdatedAt});   // + final fields of the same names
//  }
//  abstract interface class RemoteStore {     // scoped to the signed-in user (RLS)
//    Future<void> upsertPlaces(List<RemotePlace> rows);  // on (user_id, id); trigger drops not-newer rows
//    Future<List<RemotePlace>> pullSince(DateTime? since, {int limit = 500}); // server_updated_at > since, asc
//  }
//  abstract interface class AuthService {
//    String? get currentUserId; Stream<String?> get onAuthChange;   // uid, or null when signed out
//    Future<String> signInEmail(String email, String password);     // returns uid
//    Future<String> signUpEmail(String email, String password);
//    Future<String> signInGoogle();
//    Future<void> signOut();
//  }
//  T-034 adds (remote_store.dart): RemoteClimb / RemoteWish (see t034_climbs_sync_test.dart header) and
//    upsertClimbs, pullClimbsSince, upsertWishlist, pullWishlistSince on RemoteStore.
//  Real implementations (supabase_flutter, google_sign_in) live in lib/sync; tests never import them.
import 'dart:async';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:summit_tracker/data/data.dart';
import 'package:summit_tracker/sync/sync.dart';

/// Thrown by [FakeRemote] when it is "offline".
class FakeOffline implements Exception {
  const FakeOffline();
}

/// In-memory copy of the server rule (T-008 trigger): newer updated_at wins, equal or older is dropped,
/// server_updated_at is a strictly rising server clock. sync_scenarios.json proves it matches PGlite.
class FakeRemote implements RemoteStore {
  final rows = <String, RemotePlace>{};
  DateTime serverClock = DateTime.utc(2026, 6, 1);
  bool offline = false;

  /// Throw [FakeOffline] after the next upsert has written its rows (the reply is lost).
  bool failAfterNextWrite = false;

  /// Runs inside upsertPlaces, before the rows are written (edit-during-push tests).
  Future<void> Function(List<RemotePlace> rows)? onUpsert;

  int upsertCalls = 0;
  int upsertedRows = 0;
  final pullArgs = <DateTime?>[];
  final pullLimits = <int>[];

  DateTime _tick() => serverClock = serverClock.add(const Duration(milliseconds: 1));

  /// Puts a row on the server as if another device wrote it. [serverAt] overrides the server clock.
  void seed(RemotePlace r, {DateTime? serverAt}) => rows[r.id] = _with(r, serverAt ?? _tick());

  RemotePlace _with(RemotePlace r, DateTime server) => RemotePlace(
        id: r.id,
        countryId: r.countryId,
        status: r.status,
        year: r.year,
        visitCount: r.visitCount,
        notes: r.notes,
        createdAt: r.createdAt,
        updatedAt: r.updatedAt,
        deletedAt: r.deletedAt,
        serverUpdatedAt: server,
      );

  @override
  Future<void> upsertPlaces(List<RemotePlace> incoming) async {
    if (offline) throw const FakeOffline();
    upsertCalls++;
    upsertedRows += incoming.length;
    final hook = onUpsert;
    if (hook != null) await hook(incoming);
    for (final r in incoming) {
      final old = rows[r.id];
      if (old != null && !r.updatedAt.isAfter(old.updatedAt)) continue;
      rows[r.id] = _with(r, _tick());
    }
    if (failAfterNextWrite) {
      failAfterNextWrite = false;
      throw const FakeOffline();
    }
  }

  @override
  Future<List<RemotePlace>> pullSince(DateTime? since, {int limit = 500}) async {
    if (offline) throw const FakeOffline();
    pullArgs.add(since);
    pullLimits.add(limit);
    final out = rows.values.where((r) => since == null || r.serverUpdatedAt!.isAfter(since)).toList()
      ..sort((a, b) => a.serverUpdatedAt!.compareTo(b.serverUpdatedAt!));
    return out.take(limit).toList();
  }

  // T-034: public.climbs (key id) and public.peak_wishlist (key peakId), same server rule as places.
  final climbs = <String, RemoteClimb>{};
  final wishes = <String, RemoteWish>{};
  int upsertedClimbs = 0;
  int upsertedWishes = 0;

  void seedClimb(RemoteClimb c, {DateTime? serverAt}) => climbs[c.id] = withServerClimb(c, serverAt ?? _tick());
  void seedWish(RemoteWish w, {DateTime? serverAt}) => wishes[w.peakId] = withServerWish(w, serverAt ?? _tick());

  @override
  Future<void> upsertClimbs(List<RemoteClimb> incoming) async {
    if (offline) throw const FakeOffline();
    upsertedClimbs += incoming.length;
    for (final c in incoming) {
      final old = climbs[c.id];
      if (old != null && !c.updatedAt.isAfter(old.updatedAt)) continue;
      climbs[c.id] = withServerClimb(c, _tick());
    }
  }

  @override
  Future<List<RemoteClimb>> pullClimbsSince(DateTime? since, {int limit = 500}) async {
    if (offline) throw const FakeOffline();
    final out = climbs.values.where((r) => since == null || r.serverUpdatedAt!.isAfter(since)).toList()
      ..sort((a, b) => a.serverUpdatedAt!.compareTo(b.serverUpdatedAt!));
    return out.take(limit).toList();
  }

  @override
  Future<void> upsertWishlist(List<RemoteWish> incoming) async {
    if (offline) throw const FakeOffline();
    upsertedWishes += incoming.length;
    for (final w in incoming) {
      final old = wishes[w.peakId];
      if (old != null && !w.updatedAt.isAfter(old.updatedAt)) continue;
      wishes[w.peakId] = withServerWish(w, _tick());
    }
  }

  @override
  Future<List<RemoteWish>> pullWishlistSince(DateTime? since, {int limit = 500}) async {
    if (offline) throw const FakeOffline();
    final out = wishes.values.where((r) => since == null || r.serverUpdatedAt!.isAfter(since)).toList()
      ..sort((a, b) => a.serverUpdatedAt!.compareTo(b.serverUpdatedAt!));
    return out.take(limit).toList();
  }
}

RemoteClimb withServerClimb(RemoteClimb c, DateTime? server) => RemoteClimb(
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
      serverUpdatedAt: server,
    );

RemoteWish withServerWish(RemoteWish w, DateTime? server) => RemoteWish(
      peakId: w.peakId,
      createdAt: w.createdAt,
      updatedAt: w.updatedAt,
      deletedAt: w.deletedAt,
      serverUpdatedAt: server,
    );

/// Compile check of the [AuthService] shape. Holds no real accounts.
class FakeAuth implements AuthService {
  final _changes = StreamController<String?>.broadcast();
  @override
  String? currentUserId;
  @override
  Stream<String?> get onAuthChange => _changes.stream;
  String _set(String uid) {
    currentUserId = uid;
    _changes.add(uid);
    return uid;
  }

  @override
  Future<String> signInEmail(String email, String password) async => _set('uid-email');
  @override
  Future<String> signUpEmail(String email, String password) async => _set('uid-email');
  @override
  Future<String> signInGoogle() async => _set('uid-google');
  @override
  Future<void> signOut() async {
    currentUserId = null;
    _changes.add(null);
  }
}

RemotePlace remotePlace(String country, PlaceStatus s, DateTime at, {DateTime? deletedAt, int? year, String? notes}) =>
    RemotePlace(
      id: 'place:$country',
      countryId: country,
      status: s,
      year: year,
      visitCount: 1,
      notes: notes,
      createdAt: at,
      updatedAt: at,
      deletedAt: deletedAt,
    );

/// A device: in-memory DB, repo with a settable clock, and a SyncService on [remote].
class Device {
  Device._(this.db, this.repo, this.sync, this._clock);
  final AppDb db;
  final DriftPlacesRepository repo;
  final SyncService sync;
  final _Clock _clock;
  /// The next write gets exactly [t].
  set now(DateTime t) => _clock.t = t.subtract(const Duration(seconds: 1));

  static Future<Device> open(RemoteStore remote, {AppDb? db}) async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true; // two phones = two separate in-memory DBs
    final d = db ?? AppDb.memory();
    final c = _Clock();
    final repo = DriftPlacesRepository(d, now: () => c.t = c.t.add(const Duration(seconds: 1)));
    return Device._(d, repo, SyncService(repo, remote, d), c);
  }

  Future<String?> meta(String key) async =>
      (await (db.select(db.meta)..where((m) => m.key.equals(key))).getSingleOrNull())?.value;
}

class _Clock {
  // Each read moves 1 s, so updated_at rises.
  DateTime t = DateTime.utc(2026, 1, 1);
}
