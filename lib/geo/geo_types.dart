/// A planar point. x = longitude, y = latitude (degrees).
class Pt {
  const Pt(this.x, this.y);
  final double x;
  final double y;

  @override
  bool operator ==(Object other) => other is Pt && other.x == x && other.y == y;
  @override
  int get hashCode => Object.hash(x, y);
  @override
  String toString() => 'Pt($x, $y)';
}

/// Open ring: the last point is not a copy of the first.
typedef Ring = List<Pt>;

class Polygon {
  const Polygon({required this.outer, this.holes = const []});
  final Ring outer;
  final List<Ring> holes;
}

class Site {
  const Site(this.id, this.pos, [this.name = '']);
  final String id;
  final Pt pos;
  final String name;
}

class Area {
  const Area({
    required this.id,
    required this.name,
    required this.polygons,
    this.approximate = false,
    this.extraPolygons = const {},
  });
  final String id;
  final String name;
  final List<Polygon> polygons;

  /// Indices into [polygons] of missed islands: parts outside the basemap
  /// country polygon, shown as extra land (T-004 Part C).
  final Set<int> extraPolygons;

  /// True for generated (Voronoi) shapes.
  final bool approximate;
}

class AreaSet {
  AreaSet({
    required this.source,
    required this.version,
    required this.licence,
    required this.areas,
    this.legacyIds = const {},
  }) : _byId = {for (final a in areas) a.id: a};

  final String source;

  /// Data release version, for example '6.0.0'.
  final String version;
  final String licence;
  final List<Area> areas;

  /// Old area ID -> new area ID (CITY-08).
  final Map<String, String> legacyIds;
  final Map<String, Area> _byId;

  Area? resolve(String id) => _byId[id] ?? _byId[legacyIds[id]];
}
