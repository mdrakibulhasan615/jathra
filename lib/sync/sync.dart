// T-011 sync and auth contract. Pure Dart + drift: no supabase_flutter import here.
// The real backend (supabase_backend.dart) is not exported: tests never load it.
export 'auth.dart';
export 'remote_store.dart';
export 'sync_service.dart';
