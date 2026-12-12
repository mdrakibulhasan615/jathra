import 'package:material_ui/material_ui.dart';

import '../../design/design.dart';

/// Which peak pins show on the map and on the share card (T-039, D-006). Default [all].
enum PeakFilter {
  all('All', Ph.mountains),
  climbed('Climbed', Ph.checkCircle),
  notClimbed('Not climbed', Ph.mountains),
  wishlist('Wishlist', Ph.star),
  none('None', Ph.eyeSlash);

  const PeakFilter(this.label, this.icon);
  final String label;
  final IconData icon;

  /// Does a peak with these flags show? Pure: the data layer gives the two flags.
  bool shows({required bool climbed, required bool wishlisted}) => switch (this) {
    all => true,
    PeakFilter.climbed => climbed,
    notClimbed => !climbed,
    PeakFilter.wishlist => wishlisted,
    none => false,
  };

  /// Value for the saved choice. Unknown or null: [all].
  static PeakFilter fromName(String? name) => values.firstWhere((f) => f.name == name, orElse: () => all);
}
