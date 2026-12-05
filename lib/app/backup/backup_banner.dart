import 'package:material_ui/material_ui.dart';

import '../../design/design.dart';

/// Guest back-up prompt (D4, D19) for the `MapTabView.banner` slot. View only.
/// "Back up" opens the sign-in sheet ([onBackUp], T-011). Null: off with "Coming soon".
class BackupBanner extends StatelessWidget {
  const BackupBanner({super.key, required this.entries, required this.onNotNow, this.onBackUp});

  /// Opens the same sign-in UI as Settings ([showSignInSheet]).
  final VoidCallback? onBackUp;

  /// Live places + live area marks.
  final int entries;
  final VoidCallback onNotNow;

  @override
  Widget build(BuildContext context) {
    final marks = entries == 1 ? '1 mark' : '$entries marks';
    // Entrance: the glass-safe rise and fade (no Opacity above the glass). 120 ms fade with reduce motion.
    return Padding(
      padding: const EdgeInsets.only(top: Gap.x2),
      child: GlassEntrance(
        index: 0,
        child: GlassBanner(
          key: const Key('backup-banner'),
          title: 'Back up your $marks',
          body: onBackUp == null
              ? 'They are only on this phone now. Sign-in comes soon.'
              : 'They are only on this phone now. Sign in to keep them safe.',
          footer: Padding(
            padding: const EdgeInsets.only(top: Gap.x2),
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: Gap.x2,
              children: [
                AppButton(
                  key: const Key('backup-not-now'),
                  label: 'Not now',
                  variant: AppButtonVariant.secondary,
                  onPressed: onNotNow,
                ),
                if (onBackUp != null)
                  AppButton(
                    key: const Key('backup-back-up'),
                    label: 'Back up',
                    icon: Ph.cloudArrowUp,
                    variant: AppButtonVariant.text,
                    onPressed: onBackUp,
                  )
                else
                // Off without sign-in. The text says why, so the state is not shown by dimming alone.
                // Wrap, not Row: at large text "Coming soon" moves down and the label never breaks.
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const AppButton(
                      key: Key('backup-back-up'),
                      label: 'Back up',
                      icon: Ph.cloudArrowUp,
                      variant: AppButtonVariant.text,
                      onPressed: null,
                    ),
                    Text('Coming soon', style: TextStyles.bodySm.copyWith(color: Palette.ink3)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
