import 'package:material_ui/material_ui.dart';

import 'glass_tokens.dart';

enum StatusKind { been, lived, wishlist, unmarked }

/// Map fill pattern. Chips do not draw it.
enum StatusPattern { solid, hatch, dots, none }

/// Status = colour + icon + pattern (NFR-05, SPEC §2). Labels come from the caller.
class StatusStyle {
  const StatusStyle({required this.color0, required this.icon, required this.pattern});

  final Color color0;
  final IconData? icon;
  final StatusPattern pattern;

  // shortcut: dark only, T-023/T-025 remove this layer ([b] is ignored; light/dark are the same colour).
  Color color(Brightness b) => color0;
  Color get light => color0;
  Color get dark => color0;

  static const Map<StatusKind, StatusStyle> all = {
    StatusKind.been: StatusStyle(color0: Palette.been, icon: Ph.checkCircle, pattern: StatusPattern.solid),
    StatusKind.lived: StatusStyle(color0: Palette.lived, icon: Ph.house, pattern: StatusPattern.hatch),
    StatusKind.wishlist: StatusStyle(color0: Palette.wishlist, icon: Ph.star, pattern: StatusPattern.dots),
    StatusKind.unmarked: StatusStyle(color0: Palette.unmarked, icon: null, pattern: StatusPattern.none),
  };

  static StatusStyle of(StatusKind k) => all[k]!;
}
