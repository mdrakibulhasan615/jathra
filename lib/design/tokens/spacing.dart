/// 4pt spacing scale, radius, sizes.
abstract final class Space {
  static const double s4 = 4, s8 = 8, s12 = 12, s16 = 16, s24 = 24, s32 = 32, s48 = 48;
  static const double minTapTarget = 48;
  static const double iconSize = 24, chipIconSize = 20;
  static const double maxContentWidth = 640;

  /// Screen padding: 16, and 24 from 600 dp wide.
  static double screenPadding(double width) => width >= 600 ? 24 : 16;
}

abstract final class Radii {
  static const double sm = 8, md = 12, lg = 16;
}
