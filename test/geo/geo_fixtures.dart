import 'dart:convert';
import 'dart:io';

import 'package:summit_tracker/geo/geo.dart';

/// T-053 assets/geo/areas_manifest.json entries. Empty when the file is missing,
/// so a test must assert it is not empty.
List<Map<String, dynamic>> manifestCountries() {
  final f = File('assets/geo/areas_manifest.json');
  if (!f.existsSync()) return const [];
  return ((jsonDecode(f.readAsStringSync()) as Map)['countries'] as List)
      .cast<Map<String, dynamic>>();
}

Ring rect(double x0, double y0, double x1, double y1) =>
    [Pt(x0, y0), Pt(x1, y0), Pt(x1, y1), Pt(x0, y1)];

/// 10x10 square.
final square = Polygon(outer: rect(0, 0, 10, 10));

/// Concave L shape. Area = 100 - 25 = 75. Notch is x 5..10, y 5..10.
final lShape = Polygon(outer: const [
  Pt(0, 0), Pt(10, 0), Pt(10, 5), Pt(5, 5), Pt(5, 10), Pt(0, 10),
]);

final lSites = <Site>[
  const Site('BRN-VOR-1', Pt(2, 2)),
  const Site('BRN-VOR-2', Pt(8, 2)),
  const Site('BRN-VOR-3', Pt(2, 8)),
  const Site('BRN-VOR-4', Pt(4.5, 4)),
];

/// Sample points on an odd grid, so none lies on an edge.
Iterable<Pt> grid(double max, {int n = 40}) sync* {
  for (var i = 0; i < n; i++) {
    for (var j = 0; j < n; j++) {
      yield Pt((i + 0.4137) * max / n, (j + 0.2719) * max / n);
    }
  }
}

double totalArea(List<Area> areas) => areas
    .expand((a) => a.polygons)
    .fold(0.0, (s, p) => s + polygonArea(p));
