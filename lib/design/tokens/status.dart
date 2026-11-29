import 'package:material_ui/material_ui.dart';

enum StatusKind { been, lived, wishlist, unmarked }

/// Map fill pattern. Used by the map in T-003; chips do not draw it.
enum StatusPattern { solid, hatch, dots, none }

/// Status = colour + icon + pattern (NFR-05). Labels come from the caller.
class StatusStyle {
  const StatusStyle({
    required this.light,
    required this.dark,
    required this.icon,
    required this.pattern,
  });

  final Color light;
  final Color dark;
  final IconData? icon;
  final StatusPattern pattern;

  Color color(Brightness b) => b == Brightness.dark ? dark : light;

  static const Map<StatusKind, StatusStyle> all = {
    StatusKind.been: StatusStyle(
      light: Color(0xFF0072B2),
      dark: Color(0xFF56B4E9),
      icon: Icons.check_circle_outline_rounded,
      pattern: StatusPattern.solid,
    ),
    StatusKind.lived: StatusStyle(
      light: Color(0xFF007A5A),
      dark: Color(0xFF2FC79A),
      icon: Icons.home_rounded,
      pattern: StatusPattern.hatch,
    ),
    StatusKind.wishlist: StatusStyle(
      light: Color(0xFFB35F00),
      dark: Color(0xFFE69F00),
      icon: Icons.star_outline_rounded,
      pattern: StatusPattern.dots,
    ),
    StatusKind.unmarked: StatusStyle(
      light: Color(0xFF6B7280),
      dark: Color(0xFF8A93A3),
      icon: null,
      pattern: StatusPattern.none,
    ),
  };

  static StatusStyle of(StatusKind k) => all[k]!;
}
