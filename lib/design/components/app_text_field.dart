import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../tokens/glass_tokens.dart';

/// Text field with a visible label above. All strings come from the caller.
/// Glass style: 10% white fill, hairline rim, 2 dp focus ring, radius 16, min height 56.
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
    this.minLines,
    this.maxLines = 1,
    this.inputFormatters,
    this.obscureText = false,
    this.autofillHints,
    this.suffix,
    this.onSubmitted,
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

  /// Multi-line fields (notes): for example minLines 3, maxLines 8.
  final int? minLines;
  final int? maxLines;
  final List<TextInputFormatter>? inputFormatters;

  /// Password fields. Paste and password managers stay on (WCAG 2.2 accessible authentication).
  final bool obscureText;
  final Iterable<String>? autofillHints;

  /// Trailing control inside the field, for example a 48 dp show-password button.
  final Widget? suffix;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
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
        minLines: minLines,
        maxLines: maxLines,
        inputFormatters: inputFormatters,
        obscureText: obscureText,
        autofillHints: autofillHints,
        onSubmitted: onSubmitted,
        style: TextStyles.body,
        cursorColor: Palette.ink,
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: TextStyles.body.copyWith(color: Palette.ink3),
          filled: true,
          fillColor: Palette.fillSecondary,
          contentPadding: const EdgeInsets.all(Gap.x4),
          constraints: const BoxConstraints(minHeight: Gap.x14),
          counterText: '',
          suffixIcon: suffix,
          enabledBorder: readOnly ? none : b(Palette.rimStrong, Line.hairline),
          disabledBorder: b(Palette.rim, Line.hairline),
          focusedBorder: readOnly ? none : b(Palette.focus, Line.focus),
          errorBorder: b(Palette.danger, Line.focus),
          focusedErrorBorder: b(Palette.danger, Line.focus),
          error: errorText == null
              ? null
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Ph.warningCircle, size: IconSize.scaled(context, IconSize.sm), color: Palette.danger),
                    const SizedBox(width: Gap.x1),
                    Expanded(child: Text(errorText!, style: TextStyles.bodySm.copyWith(color: Palette.danger))),
                  ],
                ),
          helper: helperText == null ? null : Text(helperText!, style: TextStyles.bodySm),
        ),
      ),
    );

    return Opacity(
      opacity: enabled ? 1 : .38,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(child: Text(fullLabel, style: TextStyles.bodySm)),
          const SizedBox(height: Gap.x2),
          field,
        ],
      ),
    );
  }
}
