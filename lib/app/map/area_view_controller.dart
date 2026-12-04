import 'package:flutter/foundation.dart' show ValueListenable;

import 'status_colors.dart';

/// Load numbers for one area layer (milliseconds).
class AreaLoadStats {
  const AreaLoadStats({
    required this.loadMs,
    required this.geoJsonMs,
    required this.addMs,
    required this.count,
  });

  final int loadMs, geoJsonMs, addMs, count;
}

/// One tap on an area. [approximate] = rough shape from points, not a real border.
class AreaTap {
  const AreaTap(this.id, this.name, this.approximate);

  final String id, name;
  final bool approximate;
}

/// The Builder implements this on the MapLibre probe. The test page only calls it.
abstract class AreaViewController {
  /// Show the areas of one country (ISO_A3). null = back to the country view.
  void showAreas(String? iso3);

  /// Colour one area.
  void setAreaStatus(String id, Status status);

  Stream<AreaTap> get onAreaTap;

  /// null until a layer has loaded.
  ValueListenable<AreaLoadStats?> get loadStats;
}
