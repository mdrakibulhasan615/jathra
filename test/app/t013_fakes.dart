// T-013 shared fakes for account deletion tests. No `main` (see LESSONS.md).
// API the Builder writes (written first):
//
//  lib/sync/auth.dart (exported by sync.dart):
//  abstract interface class AccountRemote {          // real: Supabase storage bucket 'photos' + rpc
//    /// Object names (full, e.g. '<uid>/<id>.jpg') in bucket 'photos' under '<uid>/', sorted, one page.
//    Future<List<String>> listPhotoObjects(String uid, {required int offset, required int limit});
//    Future<void> removePhotoObjects(List<String> names);
//    Future<void> deleteAccount();                   // rpc('delete_account')
//  }
//  SyncController({..., AccountRemote? accountRemote})
//  Future<void> SyncController.deleteAccount()   // signed in only; throws on any failure (nothing after it runs)
import 'package:summit_tracker/sync/sync.dart';

import '../sync/sync_fakes.dart';

/// Server copy of bucket 'photos' with a page cap like Supabase storage list (100).
class FakeAccountRemote implements AccountRemote {
  final objects = <String>{};
  final log = <String>[];
  static const pageCap = 100;

  Object? failList, failRemove, failRpc;

  /// Runs inside deleteAccount before it succeeds (state checks at rpc time).
  Future<void> Function()? onRpc;

  @override
  Future<List<String>> listPhotoObjects(String uid, {required int offset, required int limit}) async {
    log.add('list');
    if (failList != null) throw failList!;
    final mine = objects.where((n) => n.startsWith('$uid/')).toList()..sort();
    return mine.skip(offset).take(limit < pageCap ? limit : pageCap).toList();
  }

  @override
  Future<void> removePhotoObjects(List<String> names) async {
    log.add('remove');
    if (failRemove != null) throw failRemove!;
    objects.removeAll(names);
  }

  @override
  Future<void> deleteAccount() async {
    log.add('rpc');
    if (failRpc != null) throw failRpc!;
    final hook = onRpc;
    if (hook != null) await hook();
  }
}

/// [FakeAuth] that writes sign-out into a shared log.
class LoggingAuth extends FakeAuth {
  LoggingAuth(this.log);
  final List<String> log;

  @override
  Future<void> signOut() {
    log.add('signOut');
    return super.signOut();
  }
}
