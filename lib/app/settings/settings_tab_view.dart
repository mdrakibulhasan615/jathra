import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:material_ui/material_ui.dart';

import '../../design/components/app_pressable.dart';
import '../../design/design.dart';

/// Settings tab, view only. Licences and the M0 debug screens open from here directly.
class SettingsTabView extends StatelessWidget {
  const SettingsTabView({
    super.key,
    required this.includeTerritories,
    required this.onIncludeTerritories,
    required this.onCredits,
    required this.onDeleteAll,
    this.deleting = false,
  });

  final bool includeTerritories;

  /// Null turns the switch off (for example while the value loads).
  final ValueChanged<bool>? onIncludeTerritories;

  /// Opens the credits sheet (`showCreditsSheet`).
  final VoidCallback onCredits;

  /// Called on tap. The caller asks [confirmDeleteAll] first, then deletes.
  final VoidCallback onDeleteAll;

  /// True while the delete runs: the button shows a spinner and ignores taps.
  final bool deleting;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return AppScaffold(
      title: 'Settings',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _Header('Appearance'),
          const ThemeSwitch(),
          const SizedBox(height: Space.s32),
          const _Header('Countries'),
          _Group(
            children: [
              _SwitchRow(
                key: const Key('territories-switch'),
                value: includeTerritories,
                onChanged: onIncludeTerritories,
                title: 'Include territories',
                subtitle: 'Count places such as Northern Cyprus or Somaliland in the total. '
                    'Antarctica never counts.',
              ),
            ],
          ),
          const SizedBox(height: Space.s32),
          const _Header('About'),
          _Group(
            children: [
              _LinkRow(
                icon: Icons.info_outline_rounded,
                label: 'Credits and map info',
                onTap: onCredits,
              ),
              _LinkRow(
                icon: Icons.description_outlined,
                label: 'Licences',
                onTap: () => showLicensePage(context: context),
              ),
            ],
          ),
          const SizedBox(height: Space.s32),
          const _Header('Data'),
          Text(
            'Delete all marks on this phone. This cannot be undone.',
            style: AppType.body.copyWith(color: c.textMuted),
          ),
          const SizedBox(height: Space.s12),
          Align(
            alignment: Alignment.centerLeft,
            child: AppButton(
              key: const Key('delete-all'),
              label: 'Delete all my data',
              icon: Icons.delete_forever_outlined,
              variant: AppButtonVariant.destructive,
              loading: deleting,
              onPressed: onDeleteAll,
            ),
          ),
          if (!kReleaseMode) ...[
            const SizedBox(height: Space.s32),
            const _Header('Debug'),
            Align(
              alignment: Alignment.centerLeft,
              child: AppButton(
                label: 'Debug screens (M0)',
                icon: Icons.bug_report_outlined,
                variant: AppButtonVariant.secondary,
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const DesignDemoScreen()),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Asks before delete all. True only on the "Delete all" button. Cancel has the first focus.
Future<bool> confirmDeleteAll(BuildContext context) async {
  final c = AppColors.of(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: c.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.lg)),
      title: Text('Delete all your data?', style: AppType.title.copyWith(color: c.text)),
      content: Text(
        'All marks, years, visits and notes on this phone go away. This cannot be undone.',
        style: AppType.body.copyWith(color: c.textMuted),
      ),
      actionsOverflowButtonSpacing: Space.s8,
      actions: [
        AppButton(
          label: 'Cancel',
          variant: AppButtonVariant.text,
          autofocus: true,
          onPressed: () => Navigator.of(ctx).pop(false),
        ),
        AppButton(
          key: const Key('delete-all-confirm'),
          label: 'Delete all',
          icon: Icons.delete_forever_outlined,
          variant: AppButtonVariant.destructive,
          onPressed: () => Navigator.of(ctx).pop(true),
        ),
      ],
    ),
  );
  return ok ?? false;
}

class _Header extends StatelessWidget {
  const _Header(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: Space.s8),
    child: Semantics(
      header: true,
      child: Text(text, style: AppType.label.copyWith(color: AppColors.of(context).textMuted)),
    ),
  );
}

/// Rounded surface with a thin line between rows.
class _Group extends StatelessWidget {
  const _Group({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Material(
      color: c.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.lg),
        side: BorderSide(color: c.outline),
      ),
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(height: 1, thickness: 1, color: c.outline),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// Whole row toggles. One semantics node: label, subtitle and on/off state.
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
    final c = AppColors.of(context);
    final tap = onChanged == null ? null : () => onChanged!(!value);
    return Semantics(
      container: true,
      toggled: value,
      enabled: tap != null,
      label: title,
      hint: subtitle,
      excludeSemantics: true,
      onTap: tap,
      child: AppPressable(
        onTap: tap,
        radius: 0,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.s16, vertical: Space.s12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppType.body.copyWith(color: c.text)),
                    const SizedBox(height: Space.s4),
                    Text(subtitle, style: AppType.caption.copyWith(color: c.textMuted)),
                  ],
                ),
              ),
              const SizedBox(width: Space.s12),
              Switch(
                value: value,
                onChanged: onChanged,
                // Check or cross on the thumb: the state is not shown by colour only.
                thumbIcon: WidgetStateProperty.resolveWith(
                  (s) => Icon(s.contains(WidgetState.selected) ? Icons.check_rounded : Icons.close_rounded),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: AppPressable(
        onTap: onTap,
        radius: 0,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: Space.minTapTarget + Space.s8),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.s16, vertical: Space.s12),
            child: Row(
              children: [
                Icon(icon, size: Space.iconSize, color: c.text),
                const SizedBox(width: Space.s16),
                Expanded(child: Text(label, style: AppType.body.copyWith(color: c.text))),
                const SizedBox(width: Space.s8),
                Icon(Icons.chevron_right_rounded, size: Space.iconSize, color: c.textMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
