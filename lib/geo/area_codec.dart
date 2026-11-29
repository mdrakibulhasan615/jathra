import 'dart:convert';
import 'dart:io' show gzip;
import 'dart:typed_data';

import 'geo_types.dart';

/// File format version. This is not the data release version.
const areaFormatVersion = 1;

class AreaFormatException implements Exception {
  AreaFormatException(this.message);
  final String message;
  @override
  String toString() => 'AreaFormatException: $message';
}

/// Gzip JSON. Ring = flat [x0, y0, x1, y1, ...]. Polygon = [outer, ...holes].
/// tool/geo/fetch_adm2.mjs writes the same format.
Uint8List encodeAreas(AreaSet s) {
  List<double> ring(Ring r) => [for (final p in r) ...[p.x, p.y]];
  final json = {
    'version': areaFormatVersion,
    'source': s.source,
    'dataVersion': s.version,
    'licence': s.licence,
    'legacy_ids': s.legacyIds,
    'areas': [
      for (final a in s.areas)
        {
          'id': a.id,
          'name': a.name,
          if (a.approximate) 'approximate': true,
          'polygons': [
            for (final p in a.polygons) [ring(p.outer), ...p.holes.map(ring)],
          ],
        },
    ],
  };
  return Uint8List.fromList(gzip.encode(utf8.encode(jsonEncode(json))));
}

/// Throws [AreaFormatException] for any bad or unknown input.
AreaSet decodeAreas(Uint8List bytes) {
  final Object? json;
  try {
    json = jsonDecode(utf8.decode(gzip.decode(bytes)));
  } on FormatException catch (e) {
    throw AreaFormatException('not gzip JSON: ${e.message}');
  }
  if (json is! Map<String, dynamic>) throw AreaFormatException('not an object');
  if (json['version'] != areaFormatVersion) {
    throw AreaFormatException('unknown version ${json['version']}');
  }
  T req<T>(Map m, String k) {
    final v = m[k];
    if (v is! T) throw AreaFormatException('bad "$k"');
    return v;
  }

  Ring ring(Object? r) {
    if (r is! List || r.length < 6 || r.length.isOdd) {
      throw AreaFormatException('bad ring');
    }
    return [
      for (var i = 0; i < r.length; i += 2)
        Pt((r[i] as num).toDouble(), (r[i + 1] as num).toDouble()),
    ];
  }

  try {
    return AreaSet(
      source: req<String>(json, 'source'),
      version: req<String>(json, 'dataVersion'),
      licence: req<String>(json, 'licence'),
      legacyIds: Map<String, String>.from(req<Map>(json, 'legacy_ids')),
      areas: [
        for (final a in req<List>(json, 'areas'))
          Area(
            id: req<String>(a as Map, 'id'),
            name: req<String>(a, 'name'),
            approximate: a['approximate'] == true,
            polygons: [
              for (final p in req<List>(a, 'polygons'))
                Polygon(
                  outer: ring((p as List).first),
                  holes: [for (final h in p.skip(1)) ring(h)],
                ),
            ],
          ),
      ],
    );
  } on AreaFormatException {
    rethrow;
  } on Object catch (e) {
    // Wrong JSON types (bad casts, empty lists) from an untrusted file.
    throw AreaFormatException('bad structure: $e');
  }
}
