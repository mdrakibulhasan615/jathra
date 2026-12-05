import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../sync/sync.dart';
import '../safe_error.dart';
import 'account_views.dart';
import 'sync_controller.dart';

/// Fixed text for a sign-in error. Null: no text (the user cancelled).
String? authErrorText(AuthErrorKind k) => switch (k) {
      AuthErrorKind.invalidCredentials => AuthErrorText.wrongCredentials,
      AuthErrorKind.emailInUse => AuthErrorText.emailInUse,
      AuthErrorKind.weakPassword => AuthErrorText.weakPassword,
      AuthErrorKind.network => AuthErrorText.offline,
      AuthErrorKind.cancelled => null,
      AuthErrorKind.rateLimited || AuthErrorKind.unknown => AuthErrorText.unknown,
    };

/// Opens the sign-in sheet (Settings and the back-up banner). After a sign-in the first sync runs;
/// if the phone holds another account's data, the user is told and the new account signs out (data stays).
Future<void> openSignIn(BuildContext context, SyncController c) async {
  Future<void> afterSignIn() async {
    try {
      await c.syncNow();
    } on OwnerMismatch {
      // Sign out with no clear: the other account's rows stay on the phone.
      if (context.mounted) await askOwnerMismatch(context);
      try {
        await c.signOut(clear: false);
      } catch (e) {
        debugPrint('Owner mismatch sign-out: ${safeError(e)}');
      }
    }
  }

  await showSignInSheet<void>(context, builder: (_) => SignInHost(controller: c, onSignedIn: afterSignIn));
}

/// Holds the busy and error state for [SignInView]. Pops the sheet after a sign-in.
class SignInHost extends StatefulWidget {
  const SignInHost({super.key, required this.controller, required this.onSignedIn});

  final SyncController controller;

  /// Runs after a sign-in, also when the sheet closed during the call.
  final Future<void> Function() onSignedIn;

  @override
  State<SignInHost> createState() => _SignInHostState();
}

class _SignInHostState extends State<SignInHost> {
  SignInAction? _busy;
  String? _error;

  Future<void> _run(SignInAction a, Future<String> Function() f) async {
    if (_busy != null) return;
    setState(() {
      _busy = a;
      _error = null;
    });
    try {
      await widget.controller.signIn(f);
    } catch (e) {
      final kind = mapAuthError(e);
      if (kind == AuthErrorKind.unknown) debugPrint('Sign-in: ${safeError(e)}');
      if (mounted) {
        setState(() {
          _busy = null;
          _error = authErrorText(kind);
        });
      }
      return;
    }
    if (mounted) Navigator.of(context).pop();
    unawaited(widget.onSignedIn());
  }

  @override
  Widget build(BuildContext context) {
    final auth = widget.controller.auth;
    return SignInView(
      busy: _busy,
      errorText: _error,
      onGoogle: () => unawaited(_run(SignInAction.google, auth.signInGoogle)),
      onEmailSignIn: (e, p) => unawaited(_run(SignInAction.signIn, () => auth.signInEmail(e, p))),
      onEmailSignUp: (e, p) => unawaited(_run(SignInAction.signUp, () => auth.signUpEmail(e, p))),
    );
  }
}

/// Settings "Sign out": warns with the unsynced count, then signs out and clears this account's rows.
/// Returns false when the sign-out failed (the caller shows a fixed text).
Future<bool> confirmAndSignOut(BuildContext context, SyncController c) async {
  final n = await c.unsyncedCount();
  if (!context.mounted || !await confirmSignOut(context, unsynced: n)) return true;
  try {
    await c.signOut();
    return true;
  } catch (e) {
    debugPrint('Sign-out failed: ${safeError(e)}');
    return false;
  }
}
