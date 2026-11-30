import 'dart:convert';

import 'geo_types.dart';

/// Stable ID from the source shape ID.
String shapeAreaId(String iso3, String shapeId) => '$iso3-ADM2-$shapeId';

/// Stable ID for a Voronoi cell from its GeoNames id.
String voronoiSiteId(String iso3, int geonameId) => '$iso3-VOR-$geonameId';

/// Fallback ID when the source shape ID is not stable: a hash of the name
/// and the centroid rounded to 3 decimals (about 100 m).
// shortcut: a centroid near a rounding edge can flip the ID, add a legacy_ids entry then.
String areaId(String iso3, String name, Pt centroid) {
  final key =
      '$iso3|$name|${centroid.x.toStringAsFixed(3)}|'
      '${centroid.y.toStringAsFixed(3)}';
  var h = 0x811c9dc5; // FNV-1a 32-bit
  for (final b in utf8.encode(key)) {
    h = ((h ^ b) * 0x01000193) & 0xffffffff;
  }
  return '$iso3-H-${h.toRadixString(16).padLeft(8, '0')}';
}
