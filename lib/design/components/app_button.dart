import 'package:material_ui/material_ui.dart';

import '../tokens/glass_tokens.dart';
import 'press.dart';

/// [destructive]: danger colour, for actions that delete data. Pair it with an icon.
enum AppButtonVariant { primary, secondary, text, destructive }

/// Button: 52 dp high, pill (own radius: buttons sit in 20-24 dp padding).
/// Primary = solid ink, dark text (one per screen). Secondary = 10% white + rim.
/// Destructive = danger 12% fill + danger rim + danger text. Text = no fill, 48 dp high.
/// Disabled = 38% opacity. Loading = 20 dp spinner, same width, "label, loading" in TalkBack.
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
    this.semanticsLabel,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final IconData? icon;

  /// Shows a spinner, keeps the width, turns taps off.
  final bool loading;
  final bool fullWidth;
  final bool autofocus;

  /// TalkBack text when [label] alone is not clear (a button in a list row).
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg, Color? rim) = switch (variant) {
      AppButtonVariant.primary => (Palette.ink, Palette.onPrimary, null),
      AppButtonVariant.secondary => (Palette.fillSecondary, Palette.ink, Palette.rim),
      AppButtonVariant.destructive => (Palette.danger.withValues(alpha: 0.12), Palette.danger, Palette.danger.withValues(alpha: 0.5)),
      AppButtonVariant.text => (const Color(0x00FFFFFF), Palette.ink, null),
    };
    final isText = variant == AppButtonVariant.text;
    final content = Row(
      mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[
          Icon(icon, size: IconSize.scaled(context, IconSize.md), color: fg),
          const SizedBox(width: Gap.x2),
        ],
        Flexible(child: Text(label, style: TextStyles.button.copyWith(color: fg), textAlign: TextAlign.center)),
      ],
    );
    final body = loading
        ? Stack(
            alignment: Alignment.center,
            children: [
              Opacity(opacity: 0, child: content), // keeps the width
              MediaQuery.disableAnimationsOf(context)
                  ? Icon(Ph.hourglass, size: IconSize.md, color: fg)
                  : SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: Line.icon, color: fg)),
            ],
          )
        : content;
    // Press is the top widget, so finders by key get the button semantics node.
    return Press(
      onTap: loading ? null : onPressed,
      radius: Corners.full,
      label: loading ? '${semanticsLabel ?? label}, loading' : semanticsLabel ?? label,
      autofocus: autofocus,
      // A loading button keeps full opacity; only a disabled one dims.
      child: Opacity(
        opacity: onPressed == null ? 0.38 : 1,
        child: Container(
          constraints: BoxConstraints(minHeight: isText ? Gap.tap : 52, minWidth: Gap.tap),
          width: fullWidth ? double.infinity : null,
          padding: EdgeInsets.symmetric(horizontal: isText ? Gap.x4 : Gap.x6, vertical: Gap.x3),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(Corners.full),
            border: rim == null ? null : Border.all(color: rim, width: Line.hairline),
          ),
          child: Center(widthFactor: fullWidth ? null : 1, heightFactor: 1, child: body),
        ),
      ),
    );
  }
}
