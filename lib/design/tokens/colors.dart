import 'package:material_ui/material_ui.dart';

import 'glass_tokens.dart';

/// Old T-002 colour names, mapped to the glass [Palette].
class AppColors {
  const AppColors({
    required this.background,
    required this.surface,
    required this.outline,
    required this.outlineStrong,
    required this.text,
    required this.textMuted,
    required this.primary,
    required this.onPrimary,
    required this.error,
    required this.focusRing,
    required this.brightness,
  });

  final Color background;
  final Color surface;
  final Color outline;
  final Color outlineStrong;
  final Color text;
  final Color textMuted;
  final Color primary;
  final Color onPrimary;
  final Color error;
  final Color focusRing;
  final Brightness brightness;

  // shortcut: dark only, T-023/T-025 remove this layer. Values come from the glass Palette.
  static const dark = AppColors(
    brightness: Brightness.dark,
    background: Palette.bg,
    surface: Palette.bgRaised,
    outline: Palette.mapLand,
    outlineStrong: Palette.unmarked,
    text: Palette.ink,
    textMuted: Palette.ink2,
    primary: Palette.ink,
    onPrimary: Palette.onPrimary,
    error: Palette.danger,
    focusRing: Palette.focus,
  );

  /// The light theme is gone (D20). Kept as a name so old callers build.
  static const light = dark;

  /// [b] is ignored: the app is dark only.
  static AppColors forBrightness(Brightness b) => dark;

  static AppColors of(BuildContext context) =>
      dark;
}

/// WCAG contrast ratio between two opaque colours.
double contrastRatio(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  final hi = la > lb ? la : lb, lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}
