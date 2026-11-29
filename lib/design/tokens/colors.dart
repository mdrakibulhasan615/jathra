import 'package:material_ui/material_ui.dart';

/// Colour tokens, one set per mode (T-002 design spec).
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

  static const light = AppColors(
    brightness: Brightness.light,
    background: Color(0xFFF7F8FA),
    surface: Color(0xFFFFFFFF),
    outline: Color(0xFFD5DAE1),
    outlineStrong: Color(0xFF6B7280),
    text: Color(0xFF14181F),
    textMuted: Color(0xFF505A68),
    primary: Color(0xFF14181F),
    onPrimary: Color(0xFFFFFFFF),
    error: Color(0xFFB3261E),
    focusRing: Color(0xFF0072B2),
  );

  static const dark = AppColors(
    brightness: Brightness.dark,
    background: Color(0xFF0E1116),
    surface: Color(0xFF171B22),
    outline: Color(0xFF2A313B),
    outlineStrong: Color(0xFF8A93A3),
    text: Color(0xFFEEF1F5),
    textMuted: Color(0xFFA3ADBB),
    primary: Color(0xFFEEF1F5),
    onPrimary: Color(0xFF0E1116),
    error: Color(0xFFFF8A80),
    focusRing: Color(0xFF56B4E9),
  );

  static AppColors forBrightness(Brightness b) =>
      b == Brightness.dark ? dark : light;

  static AppColors of(BuildContext context) =>
      forBrightness(Theme.brightnessOf(context));
}

/// WCAG contrast ratio between two opaque colours.
double contrastRatio(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  final hi = la > lb ? la : lb, lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}
