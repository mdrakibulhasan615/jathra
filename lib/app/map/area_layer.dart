import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart' show Brightness, Color;

import '../../design/design.dart' show AppColors;
import '../../geo/geo.dart';

/// MapLibre filter for missed-island features (see [areasToGeoJson]).
const extraLandFilter = [
  '==',
  ['get', 'extra'],
  true,
];

/// Land colour of the basemap style (assets/m0/maplibre_style_*.json):
/// light = `surface`, dark = `outline`. A missed island then looks like land.
Color extraLandColor(Brightness b) => b == Brightness.dark
    ? AppColors.forBrightness(b).outline
    : AppColors.forBrightness(b).surface;

/// Area assets per country (T-004 Part A). Declared in pubspec.yaml.
const areaAssets = {
  'MYS': 'assets/geo/MYS_adm2.v20261130.json.gz',
  'BRN': 'assets/geo/BRN_vor.v20261130.json.gz',
};

/// ISO_A3 prefix of an area id (`MYS-H-...`, `BRN-VOR-...`).
String iso3OfAreaId(String id) => id.split('-').first;

/// One GeoJSON FeatureCollection. One MultiPolygon feature per area: outer ring first,
/// then holes. Rings are closed, coordinates are [lon, lat]. Rings under 3 points are dropped.
/// Missed islands ([Area.extraPolygons]) go in a second feature with the same id and
/// `extra: true`; only that feature has the `extra` property.
String areasToGeoJson(AreaSet set) {
  List<List<double>>? ring(Ring r) => r.length < 3
      ? null
      : [
          for (final p in r) [p.x, p.y],
          [r.first.x, r.first.y],
        ];
  final features = <Map<String, Object?>>[];
  for (final a in set.areas) {
    for (final extra in const [false, true]) {
      final polygons = <List<List<List<double>>>>[];
      for (final (i, p) in a.polygons.indexed) {
        if (a.extraPolygons.contains(i) != extra) continue;
        final outer = ring(p.outer);
        if (outer == null) continue;
        polygons.add([outer, ...p.holes.map(ring).nonNulls]);
      }
      if (polygons.isEmpty) continue;
      features.add({
        'type': 'Feature',
        'properties': {
          'id': a.id,
          'name': a.name,
          'approximate': a.approximate,
          'iso3': iso3OfAreaId(a.id),
          if (extra) 'extra': true,
        },
        'geometry': {'type': 'MultiPolygon', 'coordinates': polygons},
      });
    }
  }
  return jsonEncode({'type': 'FeatureCollection', 'features': features});
}

final _areaSets = <String, Future<AreaSet>>{};

/// Loaded and decoded once per asset. A failed load is not cached, so a retry can work.
Future<AreaSet> loadAreaSet(String asset) => _areaSets[asset] ??= rootBundle
    .load(asset)
    .then((b) => decodeAreas(Uint8List.sublistView(b)))
    .catchError((Object e) {
      _areaSets.remove(asset);
      throw e;
    });
