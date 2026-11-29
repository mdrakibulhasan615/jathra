// Builds rough Voronoi areas for Brunei (D7) from GeoNames sites.
// Run after fetch_adm2.mjs BRN ADM0 and fetch_geonames.mjs:
//   /c/dev/flutter/bin/dart run tool/geo/gen_brn_voronoi.dart
// Output: assets/geo/BRN_vor.v<adm0 version>.json.gz (area_codec format),
// its sha256 in SOURCES.json (needs node), and a preview .shots/brn_cells.svg.
// Coast edges follow the outline; inland edges are wavy (naturalAreasIn).
import 'dart:convert';
import 'dart:io';
import 'dart:math' show sqrt;

import 'package:summit_tracker/geo/geo.dart';

void main() {
  final dir = Directory('assets/geo');
  final adm0File = dir
      .listSync()
      .whereType<File>()
      .lastWhere((f) => RegExp(r'BRN_adm0\.v\d+\.json\.gz$').hasMatch(f.path));
  final adm0 = decodeAreas(adm0File.readAsBytesSync());
  final sitesJson = jsonDecode(File('assets/geo/BRN_sites.json').readAsStringSync());
  if (sitesJson is! Map || sitesJson['sites'] is! List) {
    throw const FormatException('BRN_sites.json: no "sites" list');
  }
  final sites = [
    for (final r in sitesJson['sites'] as List)
      Site(voronoiSiteId('BRN', r[0] as int),
          Pt((r[2] as num).toDouble(), (r[3] as num).toDouble()), r[1] as String),
  ];
  final country = adm0.areas.expand((a) => a.polygons).toList();
  // The source outline is coarse at the coast and river (some coastal sites
  // fall outside), so move outside sites just inside the nearest outline point.
  var moved = 0;
  final placed = [
    for (final s in sites)
      if (country.any((p) => pointInPolygon(s.pos, p)))
        s
      else if (_snapInside(s.pos, country) case final q?)
        (moved++, Site(s.id, q, s.name)).$2,
  ];
  final sw = Stopwatch()..start();
  final cells = naturalAreasIn(placed, country);
  sw.stop();

  double r5(double v) => (v * 1e5).round() / 1e5;
  // Rounding can join near points; drop repeats (same on both sides of an edge).
  Ring round(Ring r) {
    final out = <Pt>[];
    for (final p in r) {
      final q = Pt(r5(p.x), r5(p.y));
      if (out.isEmpty || out.last != q) out.add(q);
    }
    while (out.length > 1 && out.first == out.last) {
      out.removeLast();
    }
    return out;
  }
  final out = AreaSet(
    source: 'GeoNames points + geoBoundaries BRN ADM0 outline (Voronoi)',
    version: adm0.version,
    licence: 'GeoNames CC BY 4.0; outline ${adm0.licence}',
    areas: [
      for (final c in cells)
        Area(id: c.id, name: c.name, approximate: true, polygons: [
          for (final p in c.polygons)
            Polygon(outer: round(p.outer), holes: p.holes.map(round).toList()),
        ]),
    ],
  );
  final bytes = encodeAreas(out);
  final file = File('assets/geo/BRN_vor.v${adm0.version}.json.gz')
    ..writeAsBytesSync(bytes);
  final srcFile = File('assets/geo/SOURCES.json');
  final src = jsonDecode(srcFile.readAsStringSync()) as Map<String, dynamic>;
  src[file.uri.pathSegments.last] = {
    'generatedFrom': [adm0File.uri.pathSegments.last, 'BRN_sites.json'],
    'buildDate': DateTime.now().toUtc().toIso8601String().substring(0, 10),
    'licence': out.licence,
    'assetSha256': _sha256(file.path),
    'credit': 'Rough areas made from GeoNames (www.geonames.org, CC BY 4.0) '
        'and geoBoundaries (Public Domain outline).',
  };
  srcFile.writeAsStringSync(
      '${const JsonEncoder.withIndent('  ').convert(src)}\n');
  _writeSvg(out.areas, country, placed);
  stdout.writeln('${file.path}: ${cells.length} cells from ${sites.length} '
      'sites ($moved moved inside, ${sites.length - cells.length} dropped: '
      'too far or same position), '
      '${bytes.length} bytes, ${sw.elapsedMilliseconds} ms');
}

/// Nearest outline point plus a small step inward, or null if over ~2 km
/// away or the step does not land inside.
Pt? _snapInside(Pt p, List<Polygon> country) {
  Pt? best;
  var bestD = double.infinity;
  for (final r in country.map((c) => c.outer)) {
    for (var i = 0; i < r.length; i++) {
      final a = r[i], b = r[(i + 1) % r.length];
      final dx = b.x - a.x, dy = b.y - a.y, l = dx * dx + dy * dy;
      final t = l == 0
          ? 0.0
          : (((p.x - a.x) * dx + (p.y - a.y) * dy) / l).clamp(0.0, 1.0);
      final q = Pt(a.x + t * dx, a.y + t * dy);
      final d = (q.x - p.x) * (q.x - p.x) + (q.y - p.y) * (q.y - p.y);
      if (d < bestD) (bestD, best) = (d, q);
    }
  }
  if (best == null || bestD == 0 || bestD > 0.02 * 0.02) return null;
  // Unit direction from p to the outline; it points inward past the outline.
  final len = sqrt(bestD);
  final ux = (best.x - p.x) / len, uy = (best.y - p.y) / len;
  for (final step in [1e-4, 1e-5, 1e-3]) {
    final q = Pt(best.x + ux * step, best.y + uy * step);
    if (country.any((c) => pointInPolygon(q, c))) return q;
  }
  return null;
}

String _sha256(String path) {
  final r = Process.runSync('node', [
    '-e',
    'process.stdout.write(require("crypto").createHash("sha256")'
        '.update(require("fs").readFileSync(process.argv[1])).digest("hex"))',
    path,
  ]);
  if (r.exitCode != 0 || r.stdout is! String || (r.stdout as String).length != 64) {
    throw StateError('sha256 failed: ${r.stderr}');
  }
  return r.stdout as String;
}

/// Preview: outline in a dark stroke, cells in light fills, sites as dots.
void _writeSvg(List<Area> cells, List<Polygon> country, List<Site> sites) {
  final pts = country.expand((c) => c.outer);
  final x0 = pts.map((p) => p.x).reduce((a, b) => a < b ? a : b);
  final x1 = pts.map((p) => p.x).reduce((a, b) => a > b ? a : b);
  final y0 = pts.map((p) => p.y).reduce((a, b) => a < b ? a : b);
  final y1 = pts.map((p) => p.y).reduce((a, b) => a > b ? a : b);
  const w = 1600.0;
  final k = w / (x1 - x0), hgt = (y1 - y0) * k;
  String path(Ring r) =>
      'M${r.map((p) => '${((p.x - x0) * k).toStringAsFixed(1)},'
          '${((y1 - p.y) * k).toStringAsFixed(1)}').join('L')}Z';
  final b = StringBuffer(
      '<svg xmlns="http://www.w3.org/2000/svg" width="${w.round()}" '
      'height="${hgt.round()}" viewBox="0 0 $w $hgt">\n'
      '<rect width="100%" height="100%" fill="#ffffff"/>\n');
  for (final (i, c) in cells.indexed) {
    final d = c.polygons.expand((p) => [p.outer, ...p.holes]).map(path).join();
    b.writeln('<path d="$d" fill="hsl(${(i * 137) % 360},60%,88%)" '
        'fill-rule="evenodd" stroke="#8a8f98" stroke-width="0.6"/>');
  }
  final o = country.expand((p) => [p.outer, ...p.holes]).map(path).join();
  b.writeln('<path d="$o" fill="none" stroke="#1c1f24" stroke-width="1.6"/>');
  for (final s in sites) {
    b.writeln('<circle cx="${((s.pos.x - x0) * k).toStringAsFixed(1)}" '
        'cy="${((y1 - s.pos.y) * k).toStringAsFixed(1)}" r="2" fill="#c0392b"/>');
  }
  b.writeln('</svg>');
  File('.shots/brn_cells.svg')
    ..createSync(recursive: true)
    ..writeAsStringSync(b.toString());
}
