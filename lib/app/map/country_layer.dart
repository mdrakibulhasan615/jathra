import 'dart:convert';
import 'dart:isolate';
import 'dart:ui' as ui;

import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart' show Color;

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

/// Data-driven `fill-color`: one `match` on `iso3`, one branch per used status.
/// Unmarked countries use the default. Labels are sorted so the output is stable.
List<Object> fillColorExpression(
  Map<String, Status> statuses, {
  String key = 'iso3',
}) {
  final fallback = hexOf(statusColor(Status.unmarked));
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
      ..add(hexOf(statusColor(s)));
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
