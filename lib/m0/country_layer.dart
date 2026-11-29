import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart' show Brightness, Color;

import 'status_colors.dart';

/// Shared data for both M0 map probes: one GeoJSON source, one fill layer.
const countriesAsset = 'assets/m0/ne_110m_admin_0_countries.geojson';
const countriesSourceId = 'm0-countries';
const countriesLayerId = 'm0-countries-fill';
const countriesOpacity = 0.6;

/// ISO_A3 code of a Natural Earth feature.
/// NE sets ISO_A3 to "-99" for some countries (France, Norway). Fall back to
/// ISO_A3_EH, then ADM0_A3 (non-ISO codes such as KOS, CYN, SOL).
String? iso3Of(Map<String, Object?> props) {
  for (final key in const ['ISO_A3', 'ISO_A3_EH', 'ADM0_A3']) {
    final v = props[key];
    if (v is String && v.length == 3 && v != '-99') return v;
  }
  return null;
}

/// Keeps only geometry plus `iso3` and `name`, so less data goes to the native map.
/// Features with no usable code are dropped.
String prepareCountries(String raw) {
  final json = jsonDecode(raw) as Map<String, Object?>;
  final out = <Map<String, Object?>>[];
  for (final f in (json['features'] as List).cast<Map<String, Object?>>()) {
    final props = (f['properties'] as Map?)?.cast<String, Object?>() ?? const {};
    final iso3 = iso3Of(props);
    if (iso3 == null || f['geometry'] == null) continue;
    out.add({
      'type': 'Feature',
      'properties': {'iso3': iso3, 'name': props['NAME'] ?? iso3},
      'geometry': f['geometry'],
    });
  }
  return jsonEncode({'type': 'FeatureCollection', 'features': out});
}

Future<String>? _countries;

/// Loaded and prepared once, shared by both probes.
Future<String> loadCountries() =>
    _countries ??= rootBundle.loadString(countriesAsset).then(prepareCountries);

/// `#RRGGBB` for a colour (alpha is dropped; opacity is a layer property).
String hexOf(Color c) =>
    '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

/// Data-driven `fill-color`: one `match` on `iso3`, one branch per used status.
/// Unmarked countries use the default. Labels are sorted so the output is stable.
List<Object> fillColorExpression(Map<String, Status> statuses, Brightness b) {
  final fallback = hexOf(statusColor(Status.unmarked, b));
  final expr = <Object>[
    'match',
    ['get', 'iso3'],
  ];
  for (final s in Status.values) {
    if (s == Status.unmarked) continue;
    final codes = [for (final e in statuses.entries) if (e.value == s) e.key]..sort();
    if (codes.isEmpty) continue;
    expr..add(codes)..add(hexOf(statusColor(s, b)));
  }
  // A match needs at least one branch; with none, use a constant colour.
  if (expr.length == 2) return ['to-color', fallback];
  return expr..add(fallback);
}
