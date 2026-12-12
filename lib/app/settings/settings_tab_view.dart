import 'package:material_ui/material_ui.dart';

import '../../design/design.dart';
import '../account/account_views.dart';

/// Settings tab, view only. Account card (T-011, only when [onSignIn] or [accountEmail] is set), then three glass cards: Countries (territory toggle, bulk add), About (credits, licences),
/// Data (delete all). Licences open from here directly.
class SettingsTabView extends StatelessWidget {
  const SettingsTabView({
    super.key,
    required this.includeTerritories,
    required this.onIncludeTerritories,
    required this.onBulkAdd,
    required this.onCredits,
    required this.onDeleteAll,
    this.deleting = false,
    this.accountEmail,
    this.syncStatus = SyncStatus.synced,
    this.onSignIn,
    this.onSignOut,
    this.onExport,
    this.exporting = false,
    this.onDeleteAccount,
    this.deletingAccount = false,
  });

  /// Shares the export file (T-013). Null hides the row.
  final VoidCallback? onExport;

  /// True while the export runs: spinner, taps ignored.
  final bool exporting;

  /// Signed in only. The caller asks [confirmDeleteAccount] first, then deletes.
  final VoidCallback? onDeleteAccount;

  /// True while the account delete runs: spinner, taps ignored.
  final bool deletingAccount;

  /// Null: signed out (the row "Sign in / Create account"). Else the signed-in email.
  final String? accountEmail;

  /// Shown under the email when signed in.
  final SyncStatus syncStatus;

  /// Opens the sign-in sheet ([showSignInSheet]).
  final VoidCallback? onSignIn;

  /// The caller asks [confirmSignOut] first, then signs out.
  final VoidCallback? onSignOut;

  final bool includeTerritories;

  /// Null turns the switch off (for example while the value loads).
  final ValueChanged<bool>? onIncludeTerritories;

  /// Opens the quick pick page again (`openQuickPickAgain`).
  final VoidCallback onBulkAdd;

  /// Opens the credits sheet (`showCreditsSheet`).
  final VoidCallback onCredits;

  /// Called on tap. The caller asks [confirmDeleteAll] first, then deletes.
  final VoidCallback onDeleteAll;

  /// True while the delete runs: the button shows a spinner and ignores taps.
  final bool deleting;

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Settings',
      background: const Color(0x00000000), // the shell shows the dimmed map behind
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (accountEmail != null || onSignIn != null) ...[
            const _Header('Account'),
            GlassCard(child: _account()),
            const SizedBox(height: Gap.x6),
          ],
          const _Header('Countries'),
          GlassCard(
            child: Column(
              children: [
                _SwitchRow(
                  key: const Key('territories-switch'),
                  value: includeTerritories,
                  onChanged: onIncludeTerritories,
                  title: 'Include territories',
                  subtitle: 'Count places such as Northern Cyprus or Somaliland in the total. '
                      'Antarctica never counts.',
                ),
                const Divider(height: Line.hairline, thickness: Line.hairline, color: Palette.rim),
                ListRow(
                  key: const Key('bulk-add'),
                  icon: Ph.listPlus,
                  title: 'Add countries in bulk',
                  onTap: onBulkAdd,
                ),
              ],
            ),
          ),
          const SizedBox(height: Gap.x6),
          const _Header('About'),
          GlassCard(
            child: Column(
              children: [
                ListRow(icon: Ph.mapTrifold, title: 'Credits and map info', onTap: onCredits),
                const Divider(height: Line.hairline, thickness: Line.hairline, color: Palette.rim),
                ListRow(icon: Ph.info, title: 'Licences', onTap: () => showLicensePage(context: context)),
              ],
            ),
          ),
          const SizedBox(height: Gap.x6),
          const _Header('Data'),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (onExport != null) ...[
                  ListRow(
                    key: const Key('settings-export'),
                    icon: Ph.shareNetwork,
                    title: 'Export my data',
                    subtitle: 'A JSON file with your marks and settings. Photo files are not included.',
                    trailing: exporting ? const _Busy() : null,
                    onTap: exporting ? null : onExport,
                  ),
                  const Divider(height: Line.hairline, thickness: Line.hairline, color: Palette.rim),
                  const SizedBox(height: Gap.x4),
                ],
                const Text('Delete all marks on this phone. This cannot be undone.', style: TextStyles.bodySm),
                const SizedBox(height: Gap.x4),
                AppButton(
                  key: const Key('delete-all'),
                  label: 'Delete all my data',
                  icon: Ph.trash,
                  variant: AppButtonVariant.destructive,
                  loading: deleting,
                  onPressed: onDeleteAll,
                ),
              ],
            ),
          ),
          const SizedBox(height: Gap.x6),
        ],
      ),
    );
  }

  Widget _account() {
    final email = accountEmail;
    if (email == null) {
      return ListRow(
        key: const Key('account-sign-in'),
        icon: Ph.userCircle,
        title: 'Sign in / Create account',
        subtitle: 'Back up your marks and sync them.',
        onTap: onSignIn,
      );
    }
    return Column(
      children: [
        // Live region: TalkBack reads a sync change without a focus move.
        Semantics(
          liveRegion: true,
          child: ListRow(
            key: const Key('account-email'),
            icon: syncStatus.icon,
            iconColor: syncStatus == SyncStatus.error ? Palette.danger : null,
            title: email,
            subtitle: syncStatus.text,
          ),
        ),
        const Divider(height: Line.hairline, thickness: Line.hairline, color: Palette.rim),
        ListRow(key: const Key('account-sign-out'), icon: Ph.signOut, title: 'Sign out', onTap: onSignOut),
        if (onDeleteAccount != null) ...[
          const Divider(height: Line.hairline, thickness: Line.hairline, color: Palette.rim),
          ListRow(
            key: const Key('account-delete'),
            icon: Ph.trash,
            iconColor: Palette.danger,
            title: 'Delete account',
            subtitle: 'Removes your account, marks and photos.',
            trailing: deletingAccount ? const _Busy() : null,
            onTap: deletingAccount ? null : onDeleteAccount,
          ),
        ],
      ],
    );
  }
}

/// Asks before delete all. True only on the "Delete all" button.
/// Order (CEO decision T-025): Cancel first with the first focus, then the destructive action.
Future<bool> confirmDeleteAll(BuildContext context) async {
  final ok = await showGlassDialog<bool>(
    context,
    builder: (ctx) => GlassDialog(
      title: 'Delete all your data?',
      body: 'All marks, climbs, years, visits and notes on this phone go away. This cannot be undone.',
      actions: [
        AppButton(
          label: 'Cancel',
          variant: AppButtonVariant.secondary,
          fullWidth: true,
          autofocus: true,
          onPressed: () => Navigator.of(ctx).pop(false),
        ),
        AppButton(
          key: const Key('delete-all-confirm'),
          label: 'Delete all',
          icon: Ph.trash,
          variant: AppButtonVariant.destructive,
          fullWidth: true,
          onPressed: () => Navigator.of(ctx).pop(true),
        ),
      ],
    ),
  );
  return ok ?? false;
}

/// Asks before account delete. True only on the "Delete account" button. Same order as [confirmDeleteAll].
Future<bool> confirmDeleteAccount(BuildContext context) async {
  final ok = await showGlassDialog<bool>(
    context,
    builder: (ctx) => GlassDialog(
      title: 'Delete your account?',
      // The subscription sentence is required store text (SAFE-04): keep it word for word.
      body: 'Your account, marks, years, visits, notes and photos are removed from this phone and from the server. '
          'This cannot be undone.\n\n'
          'Deleting your account does not cancel a store subscription. Cancel it in Google Play.',
      bodyKey: const Key('delete-account-subscription-note'),
      actions: [
        AppButton(
          label: 'Cancel',
          variant: AppButtonVariant.secondary,
          fullWidth: true,
          autofocus: true,
          onPressed: () => Navigator.of(ctx).pop(false),
        ),
        AppButton(
          key: const Key('delete-account-confirm'),
          label: 'Delete account',
          icon: Ph.trash,
          variant: AppButtonVariant.destructive,
          fullWidth: true,
          onPressed: () => Navigator.of(ctx).pop(true),
        ),
      ],
    ),
  );
  return ok ?? false;
}

/// Row trailing spinner while a long task runs.
class _Busy extends StatelessWidget {
  const _Busy();

  @override
  Widget build(BuildContext context) => const SizedBox.square(
    dimension: IconSize.md,
    child: CircularProgressIndicator(strokeWidth: Line.icon, color: Palette.ink2, semanticsLabel: 'Working'),
  );
}

class _Header extends StatelessWidget {
  const _Header(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: Gap.x1, bottom: Gap.x2),
    child: Semantics(header: true, child: Text(text.toUpperCase(), style: TextStyles.label)),
  );
}

/// Whole row toggles. One semantics node: label, subtitle and on/off state.
/// The [GlassToggle] keeps the keyboard focus; a tap anywhere on the row flips it too.
class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    super.key,
    required this.value,
    required this.onChanged,
    required this.title,
    required this.subtitle,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final tap = onChanged == null ? null : () => onChanged!(!value);
    return Semantics(
      container: true,
      toggled: value,
      enabled: tap != null,
      label: title,
      hint: subtitle,
      excludeSemantics: true,
      onTap: tap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: tap,
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyles.body),
                  const SizedBox(height: Gap.x1),
                  Text(subtitle, style: TextStyles.bodySm),
                ],
              ),
            ),
            const SizedBox(width: Gap.x3),
            GlassToggle(value: value, onChanged: onChanged, label: title),
          ],
        ),
      ),
    );
  }
}
