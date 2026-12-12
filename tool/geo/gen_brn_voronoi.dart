// Builds rough Voronoi areas from GeoNames sites: Brunei (D7), Singapore (T-053).
// Run after fetch_geonames.mjs:
//   /c/dev/flutter/bin/dart run tool/geo/gen_brn_voronoi.dart [ISO3=BRN] [VERSION=20261130]
// Mask = the country polygon of the Natural Earth 50m file (the shape the map draws, T-004 Part C).
// Output: assets/geo/<ISO>_vor.v<VERSION>.json.gz (area_codec format),
// its sha256 in SOURCES.json (needs node), and a preview .shots/<iso>_cells.svg.
// Coast edges follow the outline exactly; inland edges are wavy (naturalAreasIn).
import 'dart:convert';
import 'dart:io';
import 'dart:math' show max, pow, sqrt;

import 'package:summit_tracker/geo/geo.dart';

const _names = {'BRN': 'Brunei', 'SGP': 'Singapore'}; // for the credit text
// Max move for a site outside the coarse 50m outline (degrees, about 11 km).
const _maxSnap = 0.1;
const _neFile = 'assets/m0/ne_50m_admin_0_countries.geojson';

void main(List<String> args) {
  final iso = args.isEmpty ? 'BRN' : args[0];
  // shortcut: fixed build tag, bump by hand when the inputs change
  final version = args.length > 1 ? args[1] : '20261130';
  if (!_names.containsKey(iso) || !RegExp(r'^\d{8}$').hasMatch(version)) {
    throw ArgumentError('usage: [${_names.keys.join('|')}] [YYYYMMDD]');
  }
  final sitesName = '${iso}_sites.json';
  final dir = Directory('assets/geo');
  final sitesJson = jsonDecode(
    File('assets/geo/$sitesName').readAsStringSync(),
  );
  if (sitesJson is! Map || sitesJson['sites'] is! List) {
    throw FormatException('$sitesName: no "sites" list');
  }
  final sites = [
    for (final r in sitesJson['sites'] as List)
      Site(
        voronoiSiteId(iso, r[0] as int),
        Pt((r[2] as num).toDouble(), (r[3] as num).toDouble()),
        r[1] as String,
      ),
  ];
  final country = _neCountry(iso);
  // The 50m outline is coarse at the coast and river (some coastal sites
  // fall outside), so move outside sites just inside the nearest outline point.
  var moved = 0, maxMove = 0.0;
  final notPlaced = <String>[];
  final placed = <Site>[];
  for (final s in sites) {
    if (country.any((p) => pointInPolygon(s.pos, p))) {
      placed.add(s);
    } else if (_snapInside(s.pos, country) case final q?) {
      moved++;
      maxMove = max(
        maxMove,
        sqrt(pow(q.x - s.pos.x, 2) + pow(q.y - s.pos.y, 2)),
      );
      placed.add(Site(s.id, q, s.name));
    } else {
      notPlaced.add(s.id);
    }
  }
  final sw = Stopwatch()..start();
  final cells = naturalAreasIn(placed, country);
  sw.stop();

  double r5(double v) => (v * 1e5).round() / 1e5;
  double r7(double v) => (v * 1e7).round() / 1e7;
  final outline = [
    for (final p in country) ...[p.outer, ...p.holes],
  ];
  // Outline points keep 7 decimals (the 50m file has 6), so the coast stays exact.
  bool onOutline(Pt p) => outline.any((r) => _ringDist(p, r) < 1e-9);
  // Rounding can join near points; drop repeats (same on both sides of an edge).
  Ring round(Ring r) {
    final out = <Pt>[];
    for (final p in r) {
      final q = onOutline(p) ? Pt(r7(p.x), r7(p.y)) : Pt(r5(p.x), r5(p.y));
      if (out.isEmpty || out.last != q) out.add(q);
    }
    while (out.length > 1 && out.first == out.last) {
      out.removeLast();
    }
    return out;
  }

  final out = AreaSet(
    source: 'GeoNames points + Natural Earth 50m $iso outline (Voronoi)',
    version: version,
    licence: 'GeoNames CC BY 4.0; outline Natural Earth (public domain)',
    areas: [
      for (final c in cells)
        Area(
          id: c.id,
          name: c.name,
          approximate: true,
          polygons: [
            for (final p in c.polygons)
              Polygon(
                outer: round(p.outer),
                holes: p.holes.map(round).toList(),
              ),
          ],
        ),
    ],
  );
  final bytes = encodeAreas(out);
  final file = File('assets/geo/${iso}_vor.v$version.json.gz');
  // T-018: a rerun with the same version keeps the old file as the previous asset.
  final prevCopy = file.existsSync() ? file.copySync('${file.path}.prev') : null;
  file.writeAsBytesSync(bytes);
  final name = file.uri.pathSegments.last;
  // T-018: add legacy_ids from the previous asset (before it is deleted below).
  final lg = Process.runSync('node', [
    'tool/geo/add_legacy_ids.mjs',
    file.path,
    if (prevCopy != null) prevCopy.path,
  ]);
  if (lg.exitCode != 0) throw StateError('add_legacy_ids failed: ${lg.stderr}');
  prevCopy?.deleteSync(); // only after success: a failed step keeps the old chain on disk
  stdout.write(lg.stdout);
  final srcFile = File('assets/geo/SOURCES.json');
  final src = jsonDecode(srcFile.readAsStringSync()) as Map<String, dynamic>;
  for (final old in dir.listSync().whereType<File>()) {
    final n = old.uri.pathSegments.last;
    if (RegExp('^${iso}_vor\\.v\\d+\\.json\\.gz\$').hasMatch(n) && n != name) {
      old.deleteSync();
      src.remove(n);
    }
  }
  double area(Iterable<Polygon> ps) =>
      ps.fold(0.0, (s, p) => s + polygonArea(p));
  final total = area(out.areas.expand((a) => a.polygons));
  final countryArea = area(country);
  final legacyReport = (src[name] as Map<String, dynamic>?)?['legacyIdReport'];
  src[name] = {
    'generatedFrom': [_neFile, sitesName],
    'buildDate': DateTime.now().toUtc().toIso8601String().substring(0, 10),
    'licence': out.licence,
    'clippedTo': {'file': _neFile, 'sha256': _sha256(_neFile)},
    'areaCount': out.areas.length,
    'countryArea': double.parse(countryArea.toStringAsFixed(8)),
    'totalArea': double.parse(total.toStringAsFixed(8)),
    'gapAreaAssigned': 0, // cells are cut from the outline itself: no gap
    'sitesMoved': moved,
    'sitesMaxMoveDeg': double.parse(maxMove.toStringAsFixed(5)),
    'sitesNotPlaced': notPlaced,
    'assetSha256': _sha256(file.path),
    'legacyIdReport': ?legacyReport,
    'credit':
        '${_names[iso]} rough areas: derived from GeoNames places (www.geonames.org), '
        'CC BY 4.0, cut to the Natural Earth country shape (public domain).',
  };
  srcFile.writeAsStringSync(
    '${const JsonEncoder.withIndent('  ').convert(src)}\n',
  );
  _writeSvg(iso, out.areas, country, placed);
  stdout.writeln(
    '${file.path}: ${cells.length} cells from ${sites.length} '
    'sites ($moved moved inside, max ${maxMove.toStringAsFixed(4)} deg, not placed: $notPlaced, '
    '${placed.length - cells.length} dropped: too far or same position), '
    'area ${((total - countryArea) / countryArea * 1e6).round()} ppm vs country, '
    '${bytes.length} bytes, ${sw.elapsedMilliseconds} ms',
  );
}

/// Polygons of [iso3] in the Natural Earth file (ISO_A3, then ADM0_A3, as iso3Of()).
List<Polygon> _neCountry(String iso3) {
  final j =
      jsonDecode(File(_neFile).readAsStringSync()) as Map<String, dynamic>;
  String? code(Map p) => ['ISO_A3', 'ADM0_A3']
      .map((k) => p[k])
      .whereType<String>()
      .where((v) => v.length == 3 && v != '-99')
      .firstOrNull;
  Ring ring(List c) {
    final r = [
      for (final p in c) Pt((p[0] as num).toDouble(), (p[1] as num).toDouble()),
    ];
    if (r.length > 1 && r.first == r.last) r.removeLast();
    return r;
  }

  final out = <Polygon>[];
  for (final f in j['features'] as List) {
    if (code(f['properties'] as Map) != iso3) continue;
    final g = f['geometry'] as Map;
    for (final p
        in (g['type'] == 'Polygon'
            ? [g['coordinates']]
            : g['coordinates'] as List)) {
      final rings = [for (final r in p as List) ring(r as List)];
      out.add(Polygon(outer: rings.first, holes: rings.skip(1).toList()));
    }
  }
  if (out.isEmpty) throw StateError('$iso3 not in $_neFile');
  return out;
}

double _ringDist(Pt p, Ring r) {
  var best = double.infinity;
  for (var i = 0, j = r.length - 1; i < r.length; j = i++) {
    final a = r[j], b = r[i];
    final dx = b.x - a.x, dy = b.y - a.y, l = dx * dx + dy * dy;
    final t = l == 0
        ? 0.0
        : (((p.x - a.x) * dx + (p.y - a.y) * dy) / l).clamp(0.0, 1.0);
    final ex = a.x + t * dx - p.x, ey = a.y + t * dy - p.y;
    final d = sqrt(ex * ex + ey * ey);
    if (d < best) best = d;
  }
  return best;
}

/// Nearest outline point plus a small step inward, or null if over [_maxSnap]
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
  if (best == null || bestD == 0 || bestD > _maxSnap * _maxSnap) return null;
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
  if (r.exitCode != 0 ||
      r.stdout is! String ||
      (r.stdout as String).length != 64) {
    throw StateError('sha256 failed: ${r.stderr}');
  }
  return r.stdout as String;
}

/// Preview: outline in a dark stroke, cells in light fills, sites as dots.
void _writeSvg(
  String iso,
  List<Area> cells,
  List<Polygon> country,
  List<Site> sites,
) {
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
    '<rect width="100%" height="100%" fill="#ffffff"/>\n',
  );
  for (final (i, c) in cells.indexed) {
    final d = c.polygons.expand((p) => [p.outer, ...p.holes]).map(path).join();
    b.writeln(
      '<path d="$d" fill="hsl(${(i * 137) % 360},60%,88%)" '
      'fill-rule="evenodd" stroke="#8a8f98" stroke-width="0.6"/>',
    );
  }
  final o = country.expand((p) => [p.outer, ...p.holes]).map(path).join();
  b.writeln('<path d="$o" fill="none" stroke="#1c1f24" stroke-width="1.6"/>');
  for (final s in sites) {
    b.writeln(
      '<circle cx="${((s.pos.x - x0) * k).toStringAsFixed(1)}" '
      'cy="${((y1 - s.pos.y) * k).toStringAsFixed(1)}" r="2" fill="#c0392b"/>',
    );
  }
  b.writeln('</svg>');
  File('.shots/${iso.toLowerCase()}_cells.svg')
    ..createSync(recursive: true)
    ..writeAsStringSync(b.toString());
}
