import 'package:material_ui/material_ui.dart';

/// Inter type scale. Colour comes from the theme.
abstract final class AppType {
  static const family = 'Inter';

  static TextStyle _s(double size, double line, FontWeight w) => TextStyle(
        fontFamily: family,
        fontSize: size,
        height: line / size,
        fontWeight: w,
      );

  static final display = _s(32, 40, FontWeight.w600);
  static final title = _s(22, 28, FontWeight.w600);
  static final subtitle = _s(18, 24, FontWeight.w500);
  static final body = _s(16, 24, FontWeight.w400);
  static final label = _s(14, 20, FontWeight.w500);
  static final caption = _s(12, 16, FontWeight.w400);
}
