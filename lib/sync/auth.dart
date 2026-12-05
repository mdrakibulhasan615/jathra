import 'dart:async';
import 'dart:io';

/// Sign-in for the account. Real implementation: `SupabaseAuthService` (supabase_backend.dart).
abstract interface class AuthService {
  /// The signed-in uid, or null.
  String? get currentUserId;

  /// The uid after each change, or null when signed out.
  Stream<String?> get onAuthChange;

  /// Each sign-in returns the uid. Failures throw [AuthFailure].
  Future<String> signInEmail(String email, String password);
  Future<String> signUpEmail(String email, String password);
  Future<String> signInGoogle();
  Future<void> signOut();
}

enum AuthErrorKind { invalidCredentials, emailInUse, weakPassword, rateLimited, network, cancelled, unknown }

/// A sign-in failure with no server text (a message can hold the email).
class AuthFailure implements Exception {
  const AuthFailure(this.kind);
  final AuthErrorKind kind;

  @override
  String toString() => 'AuthFailure(${kind.name})';
}

/// Supabase Auth error `code` -> kind.
AuthErrorKind authErrorFromCode(String? code) => switch (code) {
      'invalid_credentials' => AuthErrorKind.invalidCredentials,
      'email_exists' || 'user_already_exists' => AuthErrorKind.emailInUse,
      'weak_password' => AuthErrorKind.weakPassword,
      'over_request_rate_limit' || 'over_email_send_rate_limit' => AuthErrorKind.rateLimited,
      _ => AuthErrorKind.unknown,
    };

AuthErrorKind mapAuthError(Object e) => switch (e) {
      AuthFailure(:final kind) => kind,
      SocketException() || TimeoutException() => AuthErrorKind.network,
      _ => AuthErrorKind.unknown,
    };

/// Server steps of account deletion (T-013). Real implementation: `SupabaseAccountRemote` (supabase_backend.dart).
abstract interface class AccountRemote {
  /// Full object names (`<uid>/<file>`) in bucket 'photos' under `<uid>/`, sorted by name, one page.
  Future<List<String>> listPhotoObjects(String uid, {required int offset, required int limit});
  Future<void> removePhotoObjects(List<String> names);

  /// rpc delete_account: deletes the auth user (rows cascade). Fails while photo objects remain.
  Future<void> deleteAccount();
}
