import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import 'area_layer.dart' show areaAssets;

/// Fallback text only. The credit sheet shows [areaCreditText] (from SOURCES.json).
const areaCredit =
    'Area shapes: geoBoundaries (CC BY 3.0), rough shapes from GeoNames points (CC BY 4.0), '
    'country shapes: Natural Earth (public domain).';

/// Credit text from the `credit` fields of the area assets in SOURCES.json.
String areaCreditFrom(Map<String, Object?> sources) => [
  for (final path in areaAssets.values)
    if (sources[path.split('/').last] case {'credit': final String c}) c,
].join('\n');

/// Loads SOURCES.json once. Falls back to [areaCredit] if the load or parse fails.
final Future<String> areaCreditText = rootBundle
    .loadString('assets/geo/SOURCES.json')
    .then((s) => areaCreditFrom(jsonDecode(s) as Map<String, Object?>))
    .then((t) => t.isEmpty ? areaCredit : t)
    .catchError((Object _) => areaCredit);
