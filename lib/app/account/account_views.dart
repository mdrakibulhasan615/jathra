import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../design/design.dart';

// T-011 account UI, views only. No auth or sync code here: the caller passes state and callbacks.

/// The button that runs now. It shows the spinner; all other actions ignore taps.
enum SignInAction { google, signIn, signUp }

/// Fixed error texts. Never show a server message: it can hold the user's data.
abstract final class AuthErrorText {
  static const wrongCredentials = 'Wrong email or password.';
  static const emailInUse = 'This email is already used. Sign in instead.';
  static const weakPassword = 'Use a password with at least 8 characters.';
  static const offline = 'No connection. Check the internet and try again.';
  static const unknown = 'Something went wrong. Try again.';
  static const missing = 'Enter your email and password.';
}

/// Minimum password length (Supabase rule set for the beta).
const minPasswordLength = 8;

/// Sync state for the Settings account row.
enum SyncStatus {
  synced('Synced', Ph.cloudCheck),
  syncing('Syncing…', Ph.arrowsClockwise),
  offline('Offline, will sync later', Ph.cloudSlash),
  error('Sync error, retrying', Ph.cloudWarning);

  const SyncStatus(this.text, this.icon);
  final String text;
  final IconData icon;
}

/// Sheet title for [showSignInSheet].
const signInTitle = 'Sign in';

/// Opens the sign-in UI in a glass sheet (drag, Back and TalkBack dismiss close it).
/// [builder] gives a [SignInView] with live state (the caller rebuilds it on busy and error changes).
Future<T?> showSignInSheet<T>(BuildContext context, {required WidgetBuilder builder}) =>
    showGlassSheet<T>(context, title: signInTitle, builder: builder);

/// Google button, email + password, "Sign in" and "Create account". One error line (TalkBack live region).
/// Local checks before the callbacks: empty fields, and password length on "Create account".
class SignInView extends StatefulWidget {
  const SignInView({
    super.key,
    required this.onGoogle,
    required this.onEmailSignIn,
    required this.onEmailSignUp,
    this.busy,
    this.errorText,
  });

  final VoidCallback onGoogle;
  final void Function(String email, String password) onEmailSignIn;
  final void Function(String email, String password) onEmailSignUp;

  /// Null: idle. Else the pressed action shows a spinner and the others are off.
  final SignInAction? busy;

  /// One of [AuthErrorText]. Null hides the error line.
  final String? errorText;

  @override
  State<SignInView> createState() => _SignInViewState();
}

class _SignInViewState extends State<SignInView> {
  final _email = TextEditingController(), _password = TextEditingController();
  bool _show = false;
  String? _local; // a local check failed; cleared on the next submit

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(SignInView old) {
    super.didUpdateWidget(old);
    // A new error from the caller replaces the local one.
    if (widget.errorText != old.errorText && widget.errorText != null) _local = null;
  }

  void _submit({required bool create}) {
    if (widget.busy != null) return;
    final email = _email.text.trim(), password = _password.text;
    String? err;
    if (email.isEmpty || password.isEmpty) {
      err = AuthErrorText.missing;
    } else if (create && password.length < minPasswordLength) {
      err = AuthErrorText.weakPassword;
    }
    setState(() => _local = err);
    if (err != null) return;
    TextInput.finishAutofillContext();
    (create ? widget.onEmailSignUp : widget.onEmailSignIn)(email, password);
  }

  @override
  Widget build(BuildContext context) {
    final busy = widget.busy;
    VoidCallback? on(SignInAction a, VoidCallback f) => busy == null || busy == a ? f : null;
    final error = _local ?? widget.errorText;
    return SingleChildScrollView(
      child: AutofillGroup(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Keep your marks safe and use them on another phone.', style: TextStyles.body.copyWith(color: Palette.ink2)),
            const SizedBox(height: Gap.x6),
            AppButton(
              key: const Key('sign-in-google'),
              label: 'Continue with Google',
              icon: Ph.googleLogo,
              variant: AppButtonVariant.secondary,
              fullWidth: true,
              loading: busy == SignInAction.google,
              onPressed: on(SignInAction.google, widget.onGoogle),
            ),
            const SizedBox(height: Gap.x4),
            const _Or(),
            const SizedBox(height: Gap.x4),
            AppTextField(
              key: const Key('sign-in-email'),
              label: 'Email',
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: Gap.x4),
            AppTextField(
              key: const Key('sign-in-password'),
              label: 'Password',
              controller: _password,
              obscureText: !_show,
              keyboardType: TextInputType.visiblePassword,
              autofillHints: const [AutofillHints.password],
              textInputAction: TextInputAction.done,
              helperText: 'At least $minPasswordLength characters for a new account.',
              onSubmitted: (_) => _submit(create: false),
              suffix: Press(
                key: const Key('sign-in-show-password'),
                onTap: () => setState(() => _show = !_show),
                radius: Corners.full,
                label: _show ? 'Hide password' : 'Show password',
                child: SizedBox.square(
                  dimension: Gap.tap,
                  child: Icon(_show ? Ph.eyeSlash : Ph.eye, size: IconSize.scaled(context, IconSize.md, max: 1.3), color: Palette.ink2),
                ),
              ),
            ),
            ErrorLine(error, errorKey: const Key('sign-in-error')),
            AppButton(
              key: const Key('sign-in-submit'),
              label: 'Sign in',
              fullWidth: true,
              loading: busy == SignInAction.signIn,
              onPressed: on(SignInAction.signIn, () => _submit(create: false)),
            ),
            const SizedBox(height: Gap.x2),
            AppButton(
              key: const Key('sign-in-create'),
              label: 'Create account',
              variant: AppButtonVariant.text,
              fullWidth: true,
              loading: busy == SignInAction.signUp,
              onPressed: on(SignInAction.signUp, () => _submit(create: true)),
            ),
          ],
        ),
      ),
    );
  }
}

/// One error line under a form (also the Friends tab). Null [error]: only the gap.
/// Live region: TalkBack reads a new error without a focus move.
class ErrorLine extends StatelessWidget {
  const ErrorLine(this.error, {super.key, this.errorKey});

  final String? error;
  final Key? errorKey;

  @override
  Widget build(BuildContext context) => Semantics(
        liveRegion: true,
        container: true,
        child: error == null
            ? const SizedBox(height: Gap.x6)
            : Padding(
                key: errorKey,
                padding: const EdgeInsets.symmetric(vertical: Gap.x4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ExcludeSemantics(
                      child: Icon(Ph.warningCircle, size: IconSize.scaled(context, IconSize.md), color: Palette.danger),
                    ),
                    const SizedBox(width: Gap.x2),
                    Expanded(child: Text(error!, style: TextStyles.body.copyWith(color: Palette.danger))),
                  ],
                ),
              ),
      );
}

class _Or extends StatelessWidget {
  const _Or();

  @override
  Widget build(BuildContext context) => const Row(
        children: [
          Expanded(child: Divider(height: Line.hairline, thickness: Line.hairline, color: Palette.rim)),
          Padding(padding: EdgeInsets.symmetric(horizontal: Gap.x3), child: Text('or with email', style: TextStyles.bodySm)),
          Expanded(child: Divider(height: Line.hairline, thickness: Line.hairline, color: Palette.rim)),
        ],
      );
}

/// Asks before sign-out. True only on "Sign out". Cancel first with the first focus (SPEC §6).
/// [unsynced] > 0: the destructive warning (those changes are lost on this phone).
Future<bool> confirmSignOut(BuildContext context, {required int unsynced}) async {
  final lose = unsynced > 0;
  final changes = unsynced == 1 ? '1 change' : '$unsynced changes';
  final ok = await showGlassDialog<bool>(
    context,
    builder: (ctx) => GlassDialog(
      title: 'Sign out?',
      body: lose
          ? 'You have $changes not synced. Sign out anyway? They will be lost on this phone.'
          : 'All your changes are synced. Your marks leave this phone and come back when you sign in again.',
      actions: [
        AppButton(
          label: 'Cancel',
          variant: AppButtonVariant.secondary,
          fullWidth: true,
          autofocus: true,
          onPressed: () => Navigator.of(ctx).pop(false),
        ),
        AppButton(
          key: const Key('sign-out-confirm'),
          label: 'Sign out',
          icon: Ph.signOut,
          variant: lose ? AppButtonVariant.destructive : AppButtonVariant.secondary,
          fullWidth: true,
          onPressed: () => Navigator.of(ctx).pop(true),
        ),
      ],
    ),
  );
  return ok ?? false;
}

/// Owner mismatch (the phone has data from another account). One action: the caller signs the new account out.
Future<void> askOwnerMismatch(BuildContext context) => showGlassDialog<void>(
      context,
      builder: (ctx) => GlassDialog(
        title: 'Data from another account',
        body: 'This phone has data from another account. To use this account, sign in with the other account first, '
            'then sign out. The data stays on this phone.',
        actions: [
          AppButton(
            key: const Key('owner-ok'),
            label: 'OK',
            fullWidth: true,
            autofocus: true,
            onPressed: () => Navigator.of(ctx).pop(),
          ),
        ],
      ),
    );
