import 'package:material_ui/material_ui.dart';

import '../tokens/colors.dart';
import '../tokens/spacing.dart';
import '../tokens/typography.dart';
import 'app_pressable.dart';

/// [destructive]: error colour, outline, for actions that delete data. Pair it with an icon.
enum AppButtonVariant { primary, secondary, text, destructive }

/// Button. [label] comes from the caller. Use one primary per screen.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.icon,
    this.loading = false,
    this.fullWidth = false,
    this.autofocus = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final IconData? icon;

  /// Shows a spinner, keeps the width, turns taps off.
  final bool loading;
  final bool fullWidth;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final primary = variant == AppButtonVariant.primary;
    final danger = variant == AppButtonVariant.destructive;
    final fg = primary ? c.onPrimary : (danger ? c.error : c.text);
    final tap = loading ? null : onPressed;
    // A loading button keeps full opacity; only a disabled one dims.
    final dim = onPressed == null;

    final content = Row(
      mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[
          Icon(icon, size: Space.chipIconSize, color: fg),
          const SizedBox(width: Space.s8),
        ],
        Flexible(
          child: Text(label, style: AppType.label.copyWith(color: fg), textAlign: TextAlign.center),
        ),
      ],
    );
    final body = loading
        ? Stack(
            alignment: Alignment.center,
            children: [
              Opacity(opacity: 0, child: content), // keeps the width
              MediaQuery.disableAnimationsOf(context)
                  ? Icon(Icons.hourglass_empty_rounded, size: 20, color: fg)
                  : SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: fg),
                    ),
            ],
          )
        : content;

    return Semantics(
      button: true,
      enabled: !dim,
      label: label,
      excludeSemantics: true,
      onTap: tap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
            minHeight: Space.minTapTarget, minWidth: Space.minTapTarget),
        child: AppPressable(
          onTap: tap, // null while loading: no ripple, no press scale, no dim
          radius: Radii.md,
          scaleOnPress: true,
          dimWhenDisabled: dim,
          fill: primary ? c.primary : null,
          autofocus: autofocus,
          border: switch (variant) {
            AppButtonVariant.secondary => BorderSide(color: c.outlineStrong, width: 1.5),
            AppButtonVariant.destructive => BorderSide(color: c.error, width: 1.5),
            _ => null,
          },
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: Space.minTapTarget),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: variant == AppButtonVariant.text ? Space.s16 : Space.s24,
                vertical: Space.s12,
              ),
              child: Center(widthFactor: 1, child: body),
            ),
          ),
        ),
      ),
    );
  }
}
