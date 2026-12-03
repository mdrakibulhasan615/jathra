import 'dart:convert';
import 'dart:typed_data';

/// iso3 -> rings. Each ring is flat x,y pairs in 0.1 degrees (lon*10, lat*10).
typedef WorldShapes = Map<String, List<Int32List>>;

/// Parses `assets/geo/world_simple.v1.json` (`{"v":1,"scale":10,"shapes":{iso3: [[x,y,...],...]}}`).
/// Throws [FormatException] on a bad version or shape.
WorldShapes parseWorldShapes(String json) {
  final root = jsonDecode(json);
  if (root case {'v': 1, 'scale': 10, 'shapes': final Map<String, Object?> shapes}) {
    return {
      for (final MapEntry(:key, :value) in shapes.entries)
        key: switch (value) {
          final List<Object?> rings => [for (final r in rings) _ring(key, r)],
          _ => throw FormatException('world shapes: bad value for $key'),
        },
    };
  }
  throw const FormatException('world shapes: bad version or shape');
}

Int32List _ring(String key, Object? r) {
  if (r is! List<Object?> || r.length.isOdd || r.any((v) => v is! int)) {
    throw FormatException('world shapes: bad ring for $key');
  }
  return Int32List.fromList(r.cast<int>());
}
