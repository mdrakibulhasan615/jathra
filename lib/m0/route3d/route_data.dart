import 'dart:convert';
import 'dart:math' as math;

/// Pure Dart route data for T-005: asset parser, great-circle arcs, GeoJSON.

enum LegKind { flight, hike }

class Leg {
  const Leg(this.kind, this.coords);
  final LegKind kind;

  /// `[lon, lat]` or `[lon, lat, elevM]`.
  final List<List<double>> coords;
}

class Stop {
  const Stop(this.name, this.lon, this.lat);
  final String name;
  final double lon;
  final double lat;
}

/// Named `TripRoute` so it does not clash with the Flutter `Route` class.
class TripRoute {
  const TripRoute(this.id, this.title, this.legs, this.stops);
  final String id;
  final String title;
  final List<Leg> legs;
  final List<Stop> stops;
}

class RouteSet {
  const RouteSet(this.routes);
  final List<TripRoute> routes;
}

/// The route asset is bad or empty. [message] says what is wrong.
class RouteDataException implements Exception {
  const RouteDataException(this.message);
  final String message;
  @override
  String toString() => 'RouteDataException: $message';
}

Never _bad(String msg) => throw RouteDataException(msg);

T _as<T>(Object? v, String where) =>
    v is T ? v : _bad('$where: expected $T, got ${v.runtimeType}');

double _lon(Object? v, String where) {
  final d = _as<num>(v, where).toDouble();
  return d >= -180 && d <= 180 ? d : _bad('$where: longitude $d out of range');
}

double _lat(Object? v, String where) {
  final d = _as<num>(v, where).toDouble();
  return d >= -90 && d <= 90 ? d : _bad('$where: latitude $d out of range');
}

/// Parses the route asset. Throws [RouteDataException] for bad or empty input.
RouteSet parseRoutes(String json) {
  if (json.trim().isEmpty) _bad('route data is empty');
  final Object? root;
  try {
    root = jsonDecode(json);
  } on FormatException catch (e) {
    _bad('route data is not JSON (${e.message})');
  }
  final list = _as<List<Object?>>(
    _as<Map<String, Object?>>(root, 'root')['routes'],
    'routes',
  );
  if (list.isEmpty) _bad('routes: no routes');
  final ids = <String>{};
  final routes = <TripRoute>[];
  for (final (i, r) in list.indexed) {
    final m = _as<Map<String, Object?>>(r, 'routes[$i]');
    final id = _as<String>(m['id'], 'routes[$i].id');
    if (id.isEmpty || !ids.add(id)) _bad('routes[$i].id: empty or repeated');
    final legsRaw = _as<List<Object?>>(m['legs'], '$id.legs');
    if (legsRaw.isEmpty) _bad('$id.legs: no legs');
    final legs = [
      for (final (j, l) in legsRaw.indexed) _leg(l, '$id.legs[$j]'),
    ];
    final stops = [
      for (final (j, s) in _as<List<Object?>>(
        m['stops'] ?? const <Object?>[],
        '$id.stops',
      ).indexed)
        _stop(s, '$id.stops[$j]'),
    ];
    routes.add(
      TripRoute(id, _as<String>(m['title'], '$id.title'), legs, stops),
    );
  }
  return RouteSet(routes);
}

Leg _leg(Object? l, String where) {
  final m = _as<Map<String, Object?>>(l, where);
  final kind =
      LegKind.values.where((k) => k.name == m['kind']).firstOrNull ??
      _bad('$where.kind: expected flight or hike');
  final raw = _as<List<Object?>>(m['coords'], '$where.coords');
  if (raw.length < 2) _bad('$where.coords: need 2 or more points');
  final coords = [
    for (final (k, c) in raw.indexed)
      () {
        final p = _as<List<Object?>>(c, '$where.coords[$k]');
        if (p.length < 2 || p.length > 3) {
          _bad('$where.coords[$k]: need [lon, lat, elevM?]');
        }
        return [
          _lon(p[0], '$where.coords[$k]'),
          _lat(p[1], '$where.coords[$k]'),
          if (p.length == 3)
            _as<num>(p[2], '$where.coords[$k] elev').toDouble(),
        ];
      }(),
  ];
  return Leg(kind, coords);
}

Stop _stop(Object? s, String where) {
  final m = _as<Map<String, Object?>>(s, where);
  return Stop(
    _as<String>(m['name'], '$where.name'),
    _lon(m['lon'], '$where.lon'),
    _lat(m['lat'], '$where.lat'),
  );
}

const _deg = math.pi / 180;

/// [n] points on the great circle from 1 to 2 (slerp), as `[lon, lat]`.
/// The first and last points equal the inputs. Longitudes are unwrapped (each point is
/// within 180 degrees of the one before), so they can go past +-180. MapLibre and Mapbox
/// then draw the short way over the antimeridian. The last longitude can be lon2 +- 360.
/// Same point: n copies. Antipodal points have no single great circle: ArgumentError.
List<List<double>> greatCircle(
  double lon1,
  double lat1,
  double lon2,
  double lat2, {
  int n = 64,
}) {
  if (n < 2) throw ArgumentError.value(n, 'n', 'must be 2 or more');
  List<double> v(double lon, double lat) => [
    math.cos(lat * _deg) * math.cos(lon * _deg),
    math.cos(lat * _deg) * math.sin(lon * _deg),
    math.sin(lat * _deg),
  ];
  final a = v(lon1, lat1), b = v(lon2, lat2);
  final cross = [
    a[1] * b[2] - a[2] * b[1],
    a[2] * b[0] - a[0] * b[2],
    a[0] * b[1] - a[1] * b[0],
  ];
  final d = math.atan2(
    math.sqrt(cross.fold(0.0, (s, x) => s + x * x)),
    a[0] * b[0] + a[1] * b[1] + a[2] * b[2],
  );
  if (d < 1e-12) return List.generate(n, (_) => [lon1, lat1]);
  if (math.pi - d < 1e-9) {
    throw ArgumentError('antipodal points: the great circle is not defined');
  }
  final out = <List<double>>[];
  var prev = lon1;
  for (var i = 0; i < n; i++) {
    final t = i / (n - 1);
    final double lat, raw;
    if (i == 0) {
      (lat, raw) = (lat1, lon1);
    } else if (i == n - 1) {
      (lat, raw) = (lat2, lon2);
    } else {
      final ka = math.sin((1 - t) * d) / math.sin(d);
      final kb = math.sin(t * d) / math.sin(d);
      final p = [for (var k = 0; k < 3; k++) ka * a[k] + kb * b[k]];
      lat = math.atan2(p[2], math.sqrt(p[0] * p[0] + p[1] * p[1])) / _deg;
      raw = math.atan2(p[1], p[0]) / _deg;
    }
    var lon = raw;
    while (lon - prev > 180) {
      lon -= 360;
    }
    while (prev - lon > 180) {
      lon += 360;
    }
    out.add([lon, lat]);
    prev = lon;
  }
  return out;
}

/// Initial compass bearing (0-360, 0 = north) from point 1 to point 2.
double bearing(double lon1, double lat1, double lon2, double lat2) {
  final p1 = lat1 * _deg, p2 = lat2 * _deg, dl = (lon2 - lon1) * _deg;
  final y = math.sin(dl) * math.cos(p2);
  final x =
      math.cos(p1) * math.sin(p2) - math.sin(p1) * math.cos(p2) * math.cos(dl);
  return (math.atan2(y, x) / _deg + 360) % 360;
}

/// Line coordinates for one leg: flight legs become great-circle arcs, hikes stay as given.
List<List<double>> legLine(Leg leg, {int n = 64}) {
  if (leg.kind == LegKind.hike) return leg.coords;
  final out = <List<double>>[];
  for (var i = 0; i + 1 < leg.coords.length; i++) {
    final a = leg.coords[i], b = leg.coords[i + 1];
    final arc = greatCircle(a[0], a[1], b[0], b[1], n: n);
    out.addAll(i == 0 ? arc : arc.skip(1));
  }
  return out;
}

/// GeoJSON FeatureCollection: one LineString per leg (`kind`: flight|hike) and one Point per
/// stop (`kind`: stop, `name`).
String routeGeoJson(TripRoute r) => jsonEncode({
  'type': 'FeatureCollection',
  'features': [
    for (final l in r.legs)
      {
        'type': 'Feature',
        'properties': {'kind': l.kind.name},
        'geometry': {'type': 'LineString', 'coordinates': legLine(l)},
      },
    for (final s in r.stops)
      {
        'type': 'Feature',
        'properties': {'kind': 'stop', 'name': s.name},
        'geometry': {
          'type': 'Point',
          'coordinates': [s.lon, s.lat],
        },
      },
  ],
});

/// Time per replay step. easeTo does not wait (Android `mapboxMap.easeTo` returns at once),
/// so the replay waits this long after each easeTo with the same duration.
const replayStepMs = 2000;

/// Replay zoom limits. Too close at pitch 60 puts the camera inside high, exaggerated
/// terrain (black map); the DEM ends at zoom 14.
const replayMinZoom = 11.0, replayMaxZoom = 14.5;

double clampReplayZoom(double z) => z.clamp(replayMinZoom, replayMaxZoom);

/// One replay camera stop: point, zoom, bearing to the next point (null on the last one).
typedef ReplayStep = ({double lon, double lat, double zoom, double? bearing});

/// Replay steps for [r]: every leg point, consecutive equal points dropped, zoom clamped.
List<ReplayStep> replaySteps(
  TripRoute r, {
  double hikeZoom = 12.5,
  double flightZoom = 11,
}) {
  final pts = <(List<double>, double)>[];
  for (final l in r.legs) {
    for (final c in l.coords) {
      if (pts.isNotEmpty && pts.last.$1[0] == c[0] && pts.last.$1[1] == c[1]) {
        continue;
      }
      pts.add((c, l.kind == LegKind.hike ? hikeZoom : flightZoom));
    }
  }
  return [
    for (final (i, (c, z)) in pts.indexed)
      (
        lon: c[0],
        lat: c[1],
        zoom: clampReplayZoom(z),
        bearing: i + 1 < pts.length
            ? bearing(c[0], c[1], pts[i + 1].$1[0], pts[i + 1].$1[1])
            : null,
      ),
  ];
}
