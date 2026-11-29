import 'package:material_ui/material_ui.dart';

abstract final class Motion {
  static const fast = Duration(milliseconds: 120);
  static const base = Duration(milliseconds: 200);
  static const slow = Duration(milliseconds: 300);
  static const enter = Curves.easeOutCubic;
  static const exit = Curves.easeInCubic;

  /// Theme switch: glass cracks, glows, then the pieces shrink away.
  static const shatter = Duration(milliseconds: 1200);

  /// Zero when the user turns animations off (reduce motion).
  static Duration of(BuildContext context, Duration d) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : d;
}
