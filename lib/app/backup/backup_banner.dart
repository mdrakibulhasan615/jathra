import 'package:material_ui/material_ui.dart';

import '../../design/design.dart';

/// Guest back-up prompt (D4, D19) for the `MapTabView.banner` slot. View only.
/// "Back up" stays off with "Coming soon" until sign-in (T-011).
class BackupBanner extends StatelessWidget {
  const BackupBanner({super.key, required this.entries, required this.onNotNow});

  /// Live places + live area marks.
  final int entries;
  final VoidCallback onNotNow;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final pad = Space.screenPadding(MediaQuery.sizeOf(context).width);
    final marks = entries == 1 ? '1 mark' : '$entries marks';
    // Entrance: fade and a short rise. Zero with reduce motion.
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Motion.of(context, Motion.slow),
      curve: Motion.enter,
      builder: (_, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, (1 - t) * Space.s16), child: child),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(pad, 0, pad, Space.s16),
        child: Semantics(
          key: const Key('backup-banner'),
          container: true,
          liveRegion: true,
          child: Material(
            color: c.surface,
            elevation: 2,
            shadowColor: const Color(0x66000000),
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(Radii.lg),
              side: BorderSide(color: c.outline),
            ),
            // Scrolls only when the map gives less height than it needs (200% text).
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(Space.s16, Space.s16, Space.s16, Space.s8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ExcludeSemantics(
                        child: Icon(Icons.cloud_upload_outlined, size: Space.iconSize, color: c.text),
                      ),
                      const SizedBox(width: Space.s12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Back up your $marks', style: AppType.subtitle.copyWith(color: c.text)),
                            const SizedBox(height: Space.s4),
                            Text(
                              'They are only on this phone now. Sign-in comes soon.',
                              style: AppType.body.copyWith(color: c.textMuted),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: Space.s8),
                  Wrap(
                    alignment: WrapAlignment.end,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: Space.s8,
                    children: [
                      AppButton(
                        key: const Key('backup-not-now'),
                        label: 'Not now',
                        variant: AppButtonVariant.text,
                        onPressed: onNotNow,
                      ),
                      // Off until T-011. The text says why, so the state is not shown by dimming alone.
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text('Coming soon', style: AppType.caption.copyWith(color: c.textMuted)),
                          ),
                          const SizedBox(width: Space.s8),
                          const Flexible(
                            child: AppButton(
                              key: Key('backup-back-up'),
                              label: 'Back up',
                              variant: AppButtonVariant.secondary,
                              onPressed: null,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
