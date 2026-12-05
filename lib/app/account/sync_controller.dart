import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../data/data.dart';
import '../../sync/sync.dart';
import '../safe_error.dart';
import 'account_views.dart' show SyncStatus;

/// Account state for the screens: sign-in, sign-out and when sync runs (T-011).
/// Sync runs after sign-in, on app resume, [debounce] after a local write, and again with backoff after an error.
class SyncController extends ChangeNotifier with WidgetsBindingObserver {
  SyncController({
    required this.auth,
    required this.sync,
    required this.repo,
    String? Function()? email,
    this.accountRemote,
    this.debounce = const Duration(seconds: 5),
    this.maxBackoff = const Duration(minutes: 5),
  }) : _email = email ?? (() => null);

  final AuthService auth;
  final SyncService sync;
  final PlacesRepository repo;

  /// Server steps of account deletion. Null: [deleteAccount] throws.
  final AccountRemote? accountRemote;
  final String? Function() _email;
  final Duration debounce, maxBackoff;

  StreamSubscription<Object?>? _authSub, _writes;
  Timer? _timer;
  Future<void>? _running;
  bool _again = false, _signingOut = false, _disposed = false;
  int _fails = 0;
  SyncStatus _status = SyncStatus.synced;

  String? get userId => auth.currentUserId;

  /// For the Settings row only. Never log it.
  String? get email => userId == null ? null : _email();
  SyncStatus get status => _status;

  void start() {
    WidgetsBinding.instance.addObserver(this);
    _authSub = auth.onAuthChange.listen((uid) {
      if (uid == null) _timer?.cancel();
      _notify();
    }, onError: (Object e) => debugPrint('Auth stream: ${safeError(e)}'));
    // Clean rows from a pull do not start a sync: only unsynced local writes do.
    _writes = repo.watchStatuses().listen((_) async {
      if (userId != null && !_signingOut && await sync.hasUnsynced()) _schedule(debounce);
    }, onError: (Object e) => debugPrint('Sync write watch: ${safeError(e)}'));
    if (userId != null) _kick();
  }

  /// Background run: an [OwnerMismatch] only sets the status (the sign-in flow asks the user).
  void _kick() => unawaited(syncNow().catchError((Object _) {}, test: (e) => e is OwnerMismatch));

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && userId != null) _kick();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void _setStatus(SyncStatus s) {
    if (s == _status) return;
    _status = s;
    _notify();
  }

  void _schedule(Duration d) {
    _timer?.cancel();
    _timer = Timer(d, _kick);
  }

  /// One sync at a time; a call during a run starts one more run after it.
  /// Errors never reach the caller, except [OwnerMismatch] (the UI asks the user).
  Future<void> syncNow() {
    if (_running != null) {
      _again = true;
      return _running!;
    }
    return _running = _loop().whenComplete(() => _running = null);
  }

  Future<void> _loop() async {
    do {
      _again = false;
      final uid = userId;
      if (uid == null || _signingOut || _disposed) return;
      _timer?.cancel();
      _setStatus(SyncStatus.syncing);
      try {
        await sync.syncNow(uid);
        _fails = 0;
        _setStatus(SyncStatus.synced);
      } on OwnerMismatch {
        _setStatus(SyncStatus.error); // no retry: the data belongs to another account
        rethrow;
      } catch (e) {
        debugPrint('Sync failed: ${safeError(e)}');
        _fails++;
        final offline = e is SyncOffline || mapAuthError(e) == AuthErrorKind.network;
        _setStatus(offline ? SyncStatus.offline : SyncStatus.error);
        final wait = debounce * pow(2, min(_fails - 1, 10));
        _schedule(wait > maxBackoff ? maxBackoff : wait);
        return;
      }
    } while (_again);
  }

  /// Runs [signIn] (throws [AuthFailure]). The caller runs [syncNow] next and handles [OwnerMismatch].
  Future<void> signIn(Future<String> Function() signIn) async {
    await signIn();
    _fails = 0;
    _notify();
  }

  /// Unsynced place rows (the sign-out warning).
  Future<int> unsyncedCount() async => (await repo.dirtyRows()).length;

  /// Signs out. With [clear], the rows of this account leave the phone (rows of another account stay).
  Future<void> signOut({bool clear = true}) async {
    final uid = userId;
    _signingOut = true;
    _timer?.cancel();
    try {
      // A pull in flight must not write rows after the clear.
      await _running?.catchError((Object _) {});
      await auth.signOut();
      if (clear && uid != null && await sync.owner() == uid) await sync.clearLocal();
    } finally {
      _signingOut = false;
      _fails = 0;
      _status = SyncStatus.synced;
      _notify();
    }
  }

  /// Deletes the account: own photo objects, then the server account (rpc), then local rows, then sign-out.
  /// Any failure reaches the caller and no later step runs (before the rpc, the account stays as it was).
  Future<void> deleteAccount() async {
    final uid = userId, remote = accountRemote;
    if (uid == null || remote == null) throw StateError('not signed in');
    _signingOut = true; // no new sync runs from here
    _timer?.cancel();
    try {
      await _running?.catchError((Object _) {});
      // Re-list from offset 0 after each remove: removed objects shift later pages.
      final removed = <String>{};
      while (true) {
        final page = await remote.listPhotoObjects(uid, offset: 0, limit: 100);
        if (page.isEmpty) break;
        if (page.any(removed.contains)) throw StateError('photo objects not removed'); // no endless loop
        await remote.removePhotoObjects(page);
        removed.addAll(page);
      }
      await remote.deleteAccount();
      if (await sync.owner() == uid) await sync.clearLocal();
      await auth.signOut();
    } finally {
      _signingOut = false;
      _fails = 0;
      _status = SyncStatus.synced;
      _notify();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    unawaited(_authSub?.cancel());
    unawaited(_writes?.cancel());
    super.dispose();
  }
}
