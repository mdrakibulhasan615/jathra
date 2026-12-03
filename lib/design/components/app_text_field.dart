import 'package:material_ui/material_ui.dart';

import '../tokens/colors.dart';
import '../tokens/glass_tokens.dart';
import '../tokens/spacing.dart';
import '../tokens/typography.dart';

/// Text field with a visible label above. All strings come from the caller.
class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.label,
    this.controller,
    this.helperText,
    this.errorText,
    this.requiredMark,
    this.enabled = true,
    this.readOnly = false,
    this.keyboardType,
    this.onChanged,
    this.autofocus = false,
    this.textInputAction,
    this.hintText,
  });

  final String label;
  final TextEditingController? controller;
  final String? helperText;
  final String? errorText;

  /// Text such as "(required)". Shown in the label, not by colour only.
  final String? requiredMark;
  final bool enabled;
  final bool readOnly;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onChanged;
  final bool autofocus;
  final TextInputAction? textInputAction;

  /// Example text inside the field. Never the only label.
  final String? hintText;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    OutlineInputBorder b(Color color, double w) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(Corners.md),
          borderSide: BorderSide(color: color, width: w),
        );
    const none = OutlineInputBorder(borderSide: BorderSide.none);

    final fullLabel = requiredMark == null ? label : '$label $requiredMark';
    final field = Semantics(
      label: fullLabel,
      child: TextField(
        controller: controller,
        enabled: enabled,
        readOnly: readOnly,
        keyboardType: keyboardType,
        onChanged: onChanged,
        autofocus: autofocus,
        textInputAction: textInputAction,
        style: AppType.body.copyWith(color: c.text),
        cursorColor: c.text,
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: AppType.body.copyWith(color: c.textMuted),
          filled: true,
          fillColor: Palette.fillSecondary,
          contentPadding: const EdgeInsets.all(Space.s16),
          constraints: const BoxConstraints(minHeight: 56),
          enabledBorder: readOnly ? none : b(Palette.rimStrong, Line.hairline),
          disabledBorder: b(Palette.rim, Line.hairline),
          focusedBorder: readOnly ? none : b(Palette.focus, Line.focus),
          errorBorder: b(c.error, 2),
          focusedErrorBorder: b(c.error, 2),
          error: errorText == null
              ? null
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Ph.warningCircle, size: IconSize.scaled(context, IconSize.sm), color: c.error),
                    const SizedBox(width: Space.s4),
                    Expanded(
                      child: Text(errorText!, style: AppType.caption.copyWith(color: c.error)),
                    ),
                  ],
                ),
          helper: helperText == null
              ? null
              : Text(helperText!, style: AppType.caption.copyWith(color: c.textMuted)),
        ),
      ),
    );

    return Opacity(
      opacity: enabled ? 1 : .38,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: Text(
              fullLabel,
              style: TextStyles.bodySm.copyWith(color: Palette.ink2),
            ),
          ),
          const SizedBox(height: Space.s8),
          field,
        ],
      ),
    );
  }
}
