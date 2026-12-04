import 'dart:convert';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart' show Brightness, Color;

import '../../data/country_centers.dart';
import '../../design/design.dart' show MapFill, StatusKind;
import 'hatch_tile.dart';
import 'status_colors.dart';

/// Shared data for both M0 map probes: one GeoJSON source, one fill layer.
const countries50mAsset = 'assets/m0/ne_50m_admin_0_countries.geojson';
const countriesSourceId = 'm0-countries';
const countriesLayerId = 'm0-countries-fill';
const countriesOpacity = 0.6;

/// ISO_A3 code of a Natural Earth feature.
/// NE sets ISO_A3 to "-99" for some countries (France, Norway). Fall back to
/// ADM0_A3 (FRA, NOR, and non-ISO codes such as KOS, CYN, SOL).
/// ISO_A3_EH is skipped: in the 50m file it gives AUS to two separate territories.
String? iso3Of(Map<String, Object?> props) {
  for (final key in const ['ISO_A3', 'ADM0_A3']) {
    final v = props[key];
    if (v is String && v.length == 3 && v != '-99') return v;
  }
  return null;
}

/// Keeps only geometry plus `iso3` and `name`, so less data goes to the native map.
/// Features with no usable code are dropped.
/// [clampForMercator]: limits rings to lat +-85.0511 (only Antarctica changes). Both maps
/// (MapLibre flat and Mapbox globe) use it; the unclamped variant is the test baseline.
String prepareCountries(String raw, {bool clampForMercator = false}) {
  final json = jsonDecode(raw) as Map<String, Object?>;
  final out = <Map<String, Object?>>[];
  for (final f in (json['features'] as List).cast<Map<String, Object?>>()) {
    final props =
        (f['properties'] as Map?)?.cast<String, Object?>() ?? const {};
    final iso3 = iso3Of(props);
    if (iso3 == null || f['geometry'] == null) continue;
    out.add({
      'type': 'Feature',
      'properties': {'iso3': iso3, 'name': props['NAME'] ?? iso3},
      'geometry': clampForMercator
          ? _clampGeometry(f['geometry']! as Map<String, Object?>)
          : f['geometry'],
    });
  }
  return jsonEncode({'type': 'FeatureCollection', 'features': out});
}

/// Web Mercator ends at this latitude. Tiles clamp points past it to the map edge.
const mercatorMaxLat = 85.0511;

/// NE Antarctica runs along lat -89.999 (a closed cap). In Mercator tiles all those points
/// collapse onto one edge line, and the fill draws a wrong diagonal and wedge (T-010).
/// Clamp to [mercatorMaxLat] and keep only the two ends of each run on the edge.
/// Rings inside the Mercator range are not changed. The globe tiles clamp the same way.
Map<String, Object?> _clampGeometry(Map<String, Object?> g) {
  List<Object?> polygon(List<Object?> rings) => [
    for (final r in rings) _clampRing(r! as List<Object?>),
  ];
  final c = g['coordinates'] as List<Object?>?;
  if (c == null) return g;
  return switch (g['type']) {
    'Polygon' => {...g, 'coordinates': polygon(c)},
    'MultiPolygon' => {
      ...g,
      'coordinates': [for (final p in c) polygon(p! as List<Object?>)],
    },
    _ => g,
  };
}

List<Object?> _clampRing(List<Object?> ring) {
  double lat(Object? p) => ((p! as List<Object?>)[1]! as num).toDouble();
  if (!ring.any((p) => lat(p).abs() > mercatorMaxLat)) return ring;
  final pts = [
    for (final p in ring)
      [(p! as List<Object?>)[0], lat(p).clamp(-mercatorMaxLat, mercatorMaxLat)],
  ];
  bool edge(int i) => (pts[i][1]! as double).abs() == mercatorMaxLat;
  return [
    for (var i = 0; i < pts.length; i++)
      if (!(edge(i) &&
          i > 0 &&
          i < pts.length - 1 &&
          pts[i - 1][1] == pts[i][1] &&
          pts[i + 1][1] == pts[i][1]))
        pts[i],
  ];
}

final _countries = <String, Future<String>>{};

/// Loaded and prepared once per asset and variant. Both probes ask for [clampForMercator].
Future<String> loadCountries(
  String asset, {
  bool clampForMercator = false,
}) => _countries['$asset|$clampForMercator'] ??= rootBundle
    .loadString(asset)
    // 3 MB decode + encode: off the UI thread so the first map frame does not stall.
    .then((raw) => Isolate.run(() => prepareCountries(raw, clampForMercator: clampForMercator)));

/// `#RRGGBB` for a colour (alpha is dropped; opacity is a layer property).
String hexOf(Color c) =>
    '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

/// Data-driven `fill-opacity` for MapLibre: [countriesOpacity] for marked countries, 0 for
/// unmarked ones, so the own land colour shows. Used by the area fill; countries use [tintOpacityByZoom].
/// [key] is the feature property to match: `iso3` for countries, `id` for areas.
List<Object> fillOpacityExpression(
  Map<String, Status> statuses, [
  double opacity = countriesOpacity,
  String key = 'iso3',
]) {
  final codes = [
    for (final e in statuses.entries)
      if (e.value != Status.unmarked) e.key,
  ]..sort();
  if (codes.isEmpty) return ['literal', 0];
  return [
    'match',
    ['get', key],
    codes,
    opacity,
    0,
  ];
}

/// Status colours on white land stay under 3:1 at 0.6 (2.4-2.6:1), so MapLibre light uses 0.8.
double mapLibreOpacity(Brightness b) =>
    b == Brightness.light ? 0.8 : countriesOpacity;

/// Data-driven `fill-color`: one `match` on `iso3`, one branch per used status.
/// Unmarked countries use the default. Labels are sorted so the output is stable.
List<Object> fillColorExpression(
  Map<String, Status> statuses,
  Brightness b, {
  String key = 'iso3',
}) {
  final fallback = hexOf(statusColor(Status.unmarked, b));
  final expr = <Object>[
    'match',
    ['get', key],
  ];
  for (final s in Status.values) {
    if (s == Status.unmarked) continue;
    final codes = [
      for (final e in statuses.entries)
        if (e.value == s) e.key,
    ]..sort();
    if (codes.isEmpty) continue;
    expr
      ..add(codes)
      ..add(hexOf(statusColor(s, b)));
  }
  // A match needs at least one branch; with none, use a constant colour.
  if (expr.length == 2) return ['to-color', fallback];
  return expr..add(fallback);
}

// ---- Status fills by zoom (T-023). Same expressions on MapLibre and Mapbox. ----
// Zoom is the top-level input of every interpolate/step: the style spec allows `zoom` only there.

/// Pattern layer above [countriesLayerId]: Lived hatch, Wishlist dots, from [MapFill.zSolid].
const countriesPatternLayerId = 'countries-pattern';

/// Mapbox border line on the country source (the basemap `admin-0-boundary*` layers are hidden).
const countriesBorderLayerId = 'countries-border';

/// Style image id of a map pattern. [large]: the open tile used from [MapFill.zLarge].
String patternImageId(StatusKind k, {required bool large}) =>
    '${k == StatusKind.lived ? 'hatch' : 'dots'}-${large ? 'l' : 's'}';

/// Sorted codes per status. Unmarked is dropped.
List<String> _codes(Map<String, Status> statuses, Set<Status> want) => [
  for (final e in statuses.entries)
    if (want.contains(e.value)) e.key,
]..sort();

/// `match` on iso3 with one branch per non-empty group, else [fallback]. No group = the fallback.
Object _match(List<(List<String>, Object)> groups, Object fallback) {
  final expr = <Object>[
    'match',
    ['get', 'iso3'],
  ];
  for (final (codes, value) in groups) {
    if (codes.isNotEmpty) expr.addAll([codes, value]);
  }
  return expr.length == 2 ? fallback : (expr..add(fallback));
}

/// `fill-opacity` of [countriesLayerId]: [MapFill.tintLow] up to zSolid, then down to the per-status
/// [MapFill.tintHigh] at zSolid + 1. Unmarked = [unmarked] (0: the own land colour shows).
List<Object> tintOpacityByZoom(Map<String, Status> statuses, {double unmarked = 0}) {
  final been = _codes(statuses, {Status.been});
  final pattern = _codes(statuses, {Status.lived, Status.wishlist});
  if (been.isEmpty && pattern.isEmpty) return ['literal', unmarked];
  return [
    'interpolate',
    ['linear'],
    ['zoom'],
    MapFill.zSolid,
    _match([(_codes(statuses, {Status.been, Status.lived, Status.wishlist}), MapFill.tintLow)], unmarked),
    MapFill.zSolid + 1,
    _match([(been, MapFill.tintHighBeen), (pattern, MapFill.tintHighPattern)], unmarked),
  ];
}

/// `fill-pattern` of [countriesPatternLayerId]: small tiles, then large tiles from [MapFill.zLarge].
List<Object> patternImageExpression(Map<String, Status> statuses) {
  Object images(bool large) => _match([
    (_codes(statuses, {Status.lived}), patternImageId(StatusKind.lived, large: large)),
    (_codes(statuses, {Status.wishlist}), patternImageId(StatusKind.wishlist, large: large)),
  ], '');
  return ['step', ['zoom'], images(false), MapFill.zLarge, images(true)];
}

/// Filter of [countriesPatternLayerId]: Lived and Wishlist countries only. No such mark = no feature.
List<Object> patternFilter(Map<String, Status> statuses) =>
    _codeFilter(_codes(statuses, {Status.lived, Status.wishlist}));

List<Object> _codeFilter(List<String> codes) =>
    codes.isEmpty ? ['literal', false] : ['match', ['get', 'iso3'], codes, true, false];

/// `fill-opacity` of [countriesPatternLayerId]: fades in over [MapFill.patternFade] from zSolid.
const List<Object> patternOpacityExpression = [
  'interpolate',
  ['linear'],
  ['zoom'],
  MapFill.zSolid,
  0,
  MapFill.zSolid + MapFill.patternFade,
  MapFill.pattern,
];

/// Builds the 4 pattern images at [dpr] and gives each to [add] with its pixel ratio.
/// Disposes every image, also when [add] throws.
Future<void> addPatternImages(
  double dpr,
  Future<void> Function(String id, ui.Image image, double pixelRatio) add,
) async {
  for (final k in const [StatusKind.lived, StatusKind.wishlist]) {
    for (final large in const [false, true]) {
      final dp = large ? MapFill.tileLarge : MapFill.tileSmall;
      final px = (dp * dpr).round();
      final img = await buildPatternTile(k, px);
      try {
        await add(patternImageId(k, large: large), img, px / dp);
      } finally {
        img.dispose();
      }
    }
  }
}

// ---- Status dots for small countries (T-023 fix loop 2). Same expressions on MapLibre and Mapbox. ----

/// Point source and circle layer of the dots. The layer goes above fills, pattern and borders.
const countriesDotSourceId = 'countries-dot-src';
const countriesDotLayerId = 'countries-dot';
const countryCentersAsset = 'assets/geo/country_centers.v1.json';

/// Point GeoJSON: one feature per centre with a [MapFill.dotClass], properties `iso3` and `dotClass`.
/// Width w = sqrt(A / cos(lat)), A = shoelace area (deg²) of the outer ring of the largest polygon.
/// A centre with no polygon gets class 2 (tiny). [countriesGeoJson] is [prepareCountries] output.
String prepareDots(String centersJson, String countriesGeoJson) {
  final largest = <String, double>{};
  final json = jsonDecode(countriesGeoJson) as Map<String, Object?>;
  for (final f in (json['features'] as List).cast<Map<String, Object?>>()) {
    final iso3 = (f['properties'] as Map?)?['iso3'];
    final g = f['geometry'] as Map?;
    final c = g?['coordinates'] as List?;
    if (iso3 is! String || c == null) continue;
    final polygons = switch (g!['type']) {
      'Polygon' => [c],
      'MultiPolygon' => c,
      _ => const <Object?>[],
    };
    for (final p in polygons.cast<List<Object?>>()) {
      if (p.isEmpty) continue;
      final a = ringArea(p.first! as List<Object?>);
      if (a > (largest[iso3] ?? 0)) largest[iso3] = a;
    }
  }
  final out = <Map<String, Object?>>[];
  parseCountryCenters(centersJson).forEach((iso3, c) {
    final a = largest[iso3];
    final cls = a == null ? 2 : MapFill.dotClass(math.sqrt(a / math.cos(c.lat * math.pi / 180)));
    if (cls == null) return;
    out.add({
      'type': 'Feature',
      'properties': {'iso3': iso3, 'dotClass': cls},
      'geometry': {
        'type': 'Point',
        'coordinates': [c.lon, c.lat],
      },
    });
  });
  return jsonEncode({'type': 'FeatureCollection', 'features': out});
}

/// Shoelace area of a ring in lon x lat deg² (always >= 0).
double ringArea(List<Object?> ring) {
  var sum = 0.0;
  for (var i = 0; i < ring.length; i++) {
    final p = ring[i]! as List<Object?>, q = ring[(i + 1) % ring.length]! as List<Object?>;
    sum += (p[0]! as num) * (q[1]! as num) - (q[0]! as num) * (p[1]! as num);
  }
  return sum.abs() / 2;
}

Future<String>? _dots;

/// Dot source data, built once off the UI thread. A failure clears the cache, so the next style load retries.
Future<String> loadDots() => _dots ??= Future(() async {
  final centers = await rootBundle.loadString(countryCentersAsset);
  final countries = await loadCountries(countries50mAsset, clampForMercator: true);
  return Isolate.run(() => prepareDots(centers, countries));
})..catchError((Object _) {
  _dots = null;
  return '';
});

/// Filter of [countriesDotLayerId]: marked countries only. No mark = no feature.
List<Object> dotFilter(Map<String, Status> statuses) =>
    _codeFilter(_codes(statuses, {Status.been, Status.lived, Status.wishlist}));

/// `circle-opacity` and `circle-stroke-opacity`: zoom at the top level, `match` on `dotClass` per stop.
/// Class i is [MapFill.dotOpacity] up to dotFadeEnd[i] - [MapFill.dotFade], then 0 at dotFadeEnd[i].
/// Stops are all fade starts and ends, so the linear interpolation is exact per class.
List<Object> dotOpacityExpression() {
  double v(int i, double z) =>
      MapFill.dotOpacity * ((MapFill.dotFadeEnd[i] - z) / MapFill.dotFade).clamp(0.0, 1.0);
  final stops = {
    for (final e in MapFill.dotFadeEnd) ...[e - MapFill.dotFade, e],
  }.toList()..sort();
  return [
    'interpolate',
    ['linear'],
    ['zoom'],
    for (final z in stops) ...[
      z,
      [
        'match',
        ['get', 'dotClass'],
        for (var i = 0; i < MapFill.dotFadeEnd.length; i++) ...[i, v(i, z)],
        0,
      ],
    ],
  ];
}
