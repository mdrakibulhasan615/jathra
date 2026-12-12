// T-011 real backend: Supabase (auth + place_statuses, T-034 climbs + peak_wishlist) and native Google sign-in.
// Not exported from sync.dart: tests use fakes. Log only with safeError; never the email or a server message.
import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../app/safe_error.dart';
import '../data/place_status.dart';
import 'auth.dart';
import 'remote_store.dart';

/// Build-time config (`--dart-define-from-file=env.local.json`), like MAPBOX_TOKEN. Never a secret key.
const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
const googleWebClientId = String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');

/// Starts Supabase. Null when the config is missing or the start fails: the app stays guest-only.
Future<SupabaseClient?> startSupabase() async {
  if (supabaseUrl.isEmpty || supabaseAnonKey.isEmpty) return null;
  try {
    final s = await Supabase.initialize(url: supabaseUrl, publishableKey: supabaseAnonKey);
    return s.client;
  } catch (e) {
    debugPrint('Supabase start failed: ${safeError(e)}');
    return null;
  }
}

const _timeout = Duration(seconds: 30);

class SupabaseRemoteStore implements RemoteStore, UserBound {
  SupabaseRemoteStore(this._client);
  final SupabaseClient _client;
  String? _bound;

  @override
  void bindUser(String uid) => _bound = uid;

  static const _table = 'place_statuses';
  static const _cols = 'id,country_id,status,year,visit_count,notes,created_at,updated_at,deleted_at,server_updated_at';

  /// The uid of this sync run. A different live session aborts the call (RLS would scope it to that account).
  String get _uid {
    final id = _bound;
    if (id == null) throw StateError('no bound user');
    if (_client.auth.currentUser?.id != id) throw const SessionChanged();
    return id;
  }

  /// Server and auth errors go to the caller as they are; a network failure becomes [SyncOffline].
  Future<T> _call<T>(Future<T> Function() f) async {
    try {
      return await f().timeout(_timeout);
    } on PostgrestException {
      rethrow;
    } on AuthFailure {
      rethrow;
    } on SessionChanged {
      rethrow;
    } on StateError {
      rethrow;
    } on AuthException catch (e) {
      if (e is AuthRetryableFetchException) throw const SyncOffline();
      rethrow;
    } catch (_) {
      throw const SyncOffline(); // socket, http client, timeout
    }
  }

  @override
  Future<void> upsertPlaces(List<RemotePlace> rows) => _call(() async {
        for (var i = 0; i < rows.length; i += 500) {
          final uid = _uid; // checked before each request
          await _client.from(_table).upsert([
            for (final r in rows.skip(i).take(500))
              {
                'user_id': uid,
                'id': r.id,
                'country_id': r.countryId,
                'status': r.status.name,
                'year': r.year,
                'visit_count': r.visitCount,
                'notes': r.notes,
                'created_at': r.createdAt.toUtc().toIso8601String(),
                'updated_at': r.updatedAt.toUtc().toIso8601String(),
                'deleted_at': r.deletedAt?.toUtc().toIso8601String(),
              },
          ], onConflict: 'user_id,id');
        }
      });

  @override
  Future<List<RemotePlace>> pullSince(DateTime? since, {int limit = 500}) => _call(() async {
        var q = _client.from(_table).select(_cols).eq('user_id', _uid);
        if (since != null) q = q.gt('server_updated_at', since.toUtc().toIso8601String());
        final rows = await q.order('server_updated_at', ascending: true).limit(limit);
        return [for (final r in rows) _parse(r)];
      });

  /// Upsert in chunks of 500, each with the checked uid.
  Future<void> _upsert<R>(String table, List<R> rows, String onConflict, Map<String, Object?> Function(R) toJson) =>
      _call(() async {
        for (var i = 0; i < rows.length; i += 500) {
          final uid = _uid; // checked before each request
          await _client
              .from(table)
              .upsert([for (final r in rows.skip(i).take(500)) {'user_id': uid, ...toJson(r)}], onConflict: onConflict);
        }
      });

  Future<List<R>> _pullTable<R>(String table, String cols, DateTime? since, int limit, R Function(Map<String, dynamic>) parse) =>
      _call(() async {
        var q = _client.from(table).select(cols).eq('user_id', _uid);
        if (since != null) q = q.gt('server_updated_at', since.toUtc().toIso8601String());
        final rows = await q.order('server_updated_at', ascending: true).limit(limit);
        return [for (final r in rows) parse(r)];
      });

  static String? _iso(DateTime? t) => t?.toUtc().toIso8601String();

  @override
  Future<void> upsertClimbs(List<RemoteClimb> rows) => _upsert('climbs', rows, 'user_id,id', (r) => {
        'id': r.id,
        'peak_id': r.peakId,
        'year': r.year,
        'month': r.month,
        'day': r.day,
        'route': r.route,
        'partners': r.partners,
        'notes': r.notes,
        'created_at': _iso(r.createdAt),
        'updated_at': _iso(r.updatedAt),
        'deleted_at': _iso(r.deletedAt),
      });

  @override
  Future<List<RemoteClimb>> pullClimbsSince(DateTime? since, {int limit = 500}) => _pullTable(
      'climbs',
      'id,peak_id,year,month,day,route,partners,notes,created_at,updated_at,deleted_at,server_updated_at',
      since,
      limit,
      (r) => RemoteClimb(
            id: r['id'] as String,
            peakId: r['peak_id'] as String,
            year: r['year'] as int,
            month: r['month'] as int?,
            day: r['day'] as int?,
            route: r['route'] as String?,
            partners: r['partners'] as String?,
            notes: r['notes'] as String?,
            createdAt: _t(r['created_at'])!,
            updatedAt: _t(r['updated_at'])!,
            deletedAt: _t(r['deleted_at']),
            serverUpdatedAt: _t(r['server_updated_at']),
          ));

  @override
  Future<void> upsertWishlist(List<RemoteWish> rows) => _upsert('peak_wishlist', rows, 'user_id,peak_id', (r) => {
        'peak_id': r.peakId,
        'created_at': _iso(r.createdAt),
        'updated_at': _iso(r.updatedAt),
        'deleted_at': _iso(r.deletedAt),
      });

  @override
  Future<List<RemoteWish>> pullWishlistSince(DateTime? since, {int limit = 500}) => _pullTable(
      'peak_wishlist',
      'peak_id,created_at,updated_at,deleted_at,server_updated_at',
      since,
      limit,
      (r) => RemoteWish(
            peakId: r['peak_id'] as String,
            createdAt: _t(r['created_at'])!,
            updatedAt: _t(r['updated_at'])!,
            deletedAt: _t(r['deleted_at']),
            serverUpdatedAt: _t(r['server_updated_at']),
          ));

  static DateTime? _t(Object? v) => v == null ? null : DateTime.parse(v as String).toUtc();

  static RemotePlace _parse(Map<String, dynamic> r) => RemotePlace(
        id: r['id'] as String,
        countryId: r['country_id'] as String,
        // Unknown text (newer server) reads as unmarked, like the local converter.
        status: PlaceStatus.values.firstWhere((s) => s.name == r['status'], orElse: () => PlaceStatus.unmarked),
        year: r['year'] as int?,
        visitCount: r['visit_count'] as int?,
        notes: r['notes'] as String?,
        createdAt: _t(r['created_at'])!,
        updatedAt: _t(r['updated_at'])!,
        deletedAt: _t(r['deleted_at']),
        serverUpdatedAt: _t(r['server_updated_at']),
      );
}

class SupabaseAuthService implements AuthService {
  SupabaseAuthService(this._client);
  final SupabaseClient _client;
  GoTrueClient get _auth => _client.auth;

  /// Raw nonce for this app run. Google gets its SHA-256; Supabase checks the pair (replay guard).
  late final String _nonce = base64Url.encode(List.generate(32, (_) => Random.secure().nextInt(256)));
  Future<void>? _google;

  /// The signed-in email, for the Settings row only. Never log it.
  String? get email => _auth.currentUser?.email;

  @override
  String? get currentUserId => _auth.currentUser?.id;

  @override
  Stream<String?> get onAuthChange => _auth.onAuthStateChange.map((s) => s.session?.user.id).distinct();

  Future<String> _run(Future<User?> Function() f) async {
    try {
      final user = await f().timeout(_timeout);
      // No session: "Confirm email" is on in the dashboard (ES7 says off for the beta).
      if (user == null || _auth.currentUser == null) throw const AuthFailure(AuthErrorKind.unknown);
      return user.id;
    } on AuthFailure {
      rethrow;
    } on AuthRetryableFetchException {
      throw const AuthFailure(AuthErrorKind.network);
    } on AuthException catch (e) {
      throw AuthFailure(authErrorFromCode(e.code));
    } on GoogleSignInException catch (e) {
      debugPrint('Google sign-in: ${e.code.name}');
      throw AuthFailure(e.code == GoogleSignInExceptionCode.canceled ? AuthErrorKind.cancelled : AuthErrorKind.unknown);
    } catch (e) {
      final kind = mapAuthError(e);
      if (kind == AuthErrorKind.unknown) debugPrint('Sign-in failed: ${safeError(e)}');
      throw AuthFailure(kind);
    }
  }

  @override
  Future<String> signInEmail(String email, String password) =>
      _run(() async => (await _auth.signInWithPassword(email: email, password: password)).user);

  @override
  Future<String> signUpEmail(String email, String password) =>
      _run(() async => (await _auth.signUp(email: email, password: password)).user);

  @override
  Future<String> signInGoogle() async {
    if (googleWebClientId.isEmpty) {
      debugPrint('Google sign-in: GOOGLE_WEB_CLIENT_ID is missing');
      throw const AuthFailure(AuthErrorKind.unknown);
    }
    return _run(() async {
      // initialize must run exactly once (google_sign_in 7).
      final init = _google ??= GoogleSignIn.instance.initialize(
        serverClientId: googleWebClientId,
        nonce: sha256.convert(utf8.encode(_nonce)).toString(),
      );
      try {
        await init;
      } catch (_) {
        _google = null; // a failed start may try again
        rethrow;
      }
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) throw const AuthFailure(AuthErrorKind.unknown);
      return (await _auth.signInWithIdToken(provider: OAuthProvider.google, idToken: idToken, nonce: _nonce)).user;
    });
  }

  @override
  Future<void> signOut() async {
    // The local session goes first (gotrue); a failed server call only leaves a server session to expire.
    try {
      await _auth.signOut();
    } catch (e) {
      debugPrint('Sign-out server call: ${safeError(e)}');
    }
    if (_auth.currentUser != null) throw const AuthFailure(AuthErrorKind.unknown);
    if (_google != null) {
      try {
        await GoogleSignIn.instance.signOut(); // the next Google sign-in shows the account picker
      } catch (e) {
        debugPrint('Google sign-out: ${safeError(e)}');
      }
    }
  }
}

class SupabaseAccountRemote implements AccountRemote {
  SupabaseAccountRemote(this._client);
  final SupabaseClient _client;

  StorageFileApi get _bucket => _client.storage.from('photos');

  @override
  Future<List<String>> listPhotoObjects(String uid, {required int offset, required int limit}) async {
    final files = await _bucket
        .list(path: uid, searchOptions: SearchOptions(limit: limit, offset: offset))
        .timeout(_timeout);
    return [for (final f in files) if (f.id != null) '$uid/${f.name}']; // id null = folder placeholder
  }

  @override
  Future<void> removePhotoObjects(List<String> names) => _bucket.remove(names).timeout(_timeout);

  @override
  Future<void> deleteAccount() async => await _client.rpc<void>('delete_account').timeout(_timeout);
}
