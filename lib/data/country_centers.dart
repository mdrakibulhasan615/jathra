import 'dart:convert';

/// Camera target for one country. Named CountryCenter: `Center` is a Flutter widget.
typedef CountryCenter = ({double lon, double lat, double zoom});

/// Parses `assets/geo/country_centers.v1.json` ({iso3: [lon, lat, zoom]}).
/// Throws [FormatException] on a bad shape.
Map<String, CountryCenter> parseCountryCenters(String json) {
  final root = jsonDecode(json);
  if (root is! Map<String, Object?>) {
    throw const FormatException('country centers: not an object');
  }
  return {
    for (final MapEntry(:key, :value) in root.entries)
      key: switch (value) {
        [final num lon, final num lat, final num zoom]
            when lon.abs() <= 180 && lat.abs() <= 90 && zoom >= 0 =>
          (lon: lon.toDouble(), lat: lat.toDouble(), zoom: zoom.toDouble()),
        _ => throw FormatException('country centers: bad value for $key'),
      },
  };
}
