// T-011 tests first: auth error mapping (pure, no supabase_flutter import).
// API (package:summit_tracker/sync/sync.dart):
//  enum AuthErrorKind { invalidCredentials, emailInUse, weakPassword, rateLimited, network, cancelled, unknown }
//  AuthErrorKind authErrorFromCode(String? code);  // Supabase Auth error `code` string
//  AuthErrorKind mapAuthError(Object e);            // AuthFailure -> its kind; SocketException,
//                                                   // TimeoutException -> network; else unknown
//  class AuthFailure implements Exception { const AuthFailure(this.kind); final AuthErrorKind kind; }
//  The real AuthService turns Supabase AuthException (via .code) and a Google sign-in cancel into AuthFailure.
//  Logs use safeError; never the email.
import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:summit_tracker/sync/sync.dart';

import 'sync_fakes.dart';

void main() {
  test('Supabase auth codes map to a kind', () {
    const cases = {
      'invalid_credentials': AuthErrorKind.invalidCredentials,
      'email_exists': AuthErrorKind.emailInUse,
      'user_already_exists': AuthErrorKind.emailInUse,
      'weak_password': AuthErrorKind.weakPassword,
      'over_request_rate_limit': AuthErrorKind.rateLimited,
      'over_email_send_rate_limit': AuthErrorKind.rateLimited,
    };
    for (final e in cases.entries) {
      expect(authErrorFromCode(e.key), e.value, reason: e.key);
    }
  });

  test('unknown or missing code is unknown', () {
    expect(authErrorFromCode(null), AuthErrorKind.unknown);
    expect(authErrorFromCode(''), AuthErrorKind.unknown);
    expect(authErrorFromCode('some_new_code'), AuthErrorKind.unknown);
  });

  test('exceptions map to a kind', () {
    expect(mapAuthError(const SocketException('no route')), AuthErrorKind.network);
    expect(mapAuthError(TimeoutException('slow')), AuthErrorKind.network);
    expect(mapAuthError(const AuthFailure(AuthErrorKind.cancelled)), AuthErrorKind.cancelled);
    expect(mapAuthError(StateError('x')), AuthErrorKind.unknown);
  });

  test('AuthService shape: sign in, change stream, sign out', () async {
    final AuthService auth = FakeAuth();
    final seen = <String?>[];
    final sub = auth.onAuthChange.listen(seen.add);
    expect(await auth.signInGoogle(), isNotEmpty);
    expect(auth.currentUserId, isNotNull);
    await auth.signOut();
    await Future<void>.delayed(Duration.zero);
    expect(auth.currentUserId, isNull);
    expect(seen.last, isNull);
    await sub.cancel();
  });
}
