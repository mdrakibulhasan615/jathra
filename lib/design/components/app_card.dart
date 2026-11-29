import 'package:material_ui/material_ui.dart';

import '../tokens/colors.dart';
import '../tokens/spacing.dart';
import '../tokens/typography.dart';
import 'app_button.dart';
import 'app_pressable.dart';

/// Card with title, body and trailing slots. Tappable when [onTap] is set.
class AppCard extends StatelessWidget {
  const AppCard({super.key, this.title, this.body, this.trailing, this.onTap})
      : emptyIcon = null,
        emptyMessage = null,
        actionLabel = null,
        onAction = null;

  /// Empty variant: icon + one line + one text button.
  const AppCard.empty({
    super.key,
    required IconData icon,
    required String message,
    required this.actionLabel,
    required this.onAction,
  })  : emptyIcon = icon,
        emptyMessage = message,
        title = null,
        body = null,
        trailing = null,
        onTap = null;

  final String? title;
  final Widget? body;
  final Widget? trailing;
  final VoidCallback? onTap;
  final IconData? emptyIcon;
  final String? emptyMessage;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final empty = emptyIcon != null;
    final Widget content = empty
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(emptyIcon, size: Space.iconSize, color: c.textMuted),
              const SizedBox(height: Space.s8),
              Text(emptyMessage!, style: AppType.body.copyWith(color: c.text)),
              const SizedBox(height: Space.s8),
              AppButton(
                  label: actionLabel!, onPressed: onAction, variant: AppButtonVariant.text),
            ],
          )
        : Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (title != null)
                      Text(title!, style: AppType.subtitle.copyWith(color: c.text)),
                    if (title != null && body != null) const SizedBox(height: Space.s8),
                    if (body != null)
                      DefaultTextStyle(
                          style: AppType.body.copyWith(color: c.textMuted), child: body!),
                  ],
                ),
              ),
              if (trailing != null) ...[const SizedBox(width: Space.s12), trailing!],
            ],
          );
    return AppPressable(
      // The empty card holds its own button, so the card itself is not tappable.
      onTap: empty ? null : onTap,
      dimWhenDisabled: false,
      radius: Radii.lg,
      fill: c.surface,
      border: BorderSide(color: c.outline),
      shadows: c.brightness == Brightness.light
          ? const [BoxShadow(color: Color(0x14000000), blurRadius: 8, offset: Offset(0, 2))]
          : null,
      child: SizedBox(
        width: double.infinity,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: Space.minTapTarget),
          child: Padding(padding: const EdgeInsets.all(Space.s16), child: content),
        ),
      ),
    );
  }
}
