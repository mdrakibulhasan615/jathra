import 'models.dart';

typedef LatLng = ({double lat, double lng});

final _degrees = RegExp(r'^\s*(-?[\d.]+)\s*°?\s*,\s*(-?[\d.]+)\s*°?\s*$');
final _geoUri = RegExp(r'^\s*geo:\s*(-?[\d.]+)\s*,\s*(-?[\d.]+)\s*$');

/// Reads "48.85°, 2.35°", "geo:48.85,2.35" or {"latLng": ...}. Returns null if bad.
LatLng? parsePoint(Object? v) {
  if (v is Map) v = v['latLng'];
  if (v is! String) return null;
  final m = _degrees.firstMatch(v) ?? _geoUri.firstMatch(v);
  if (m == null) return null;
  final lat = double.tryParse(m[1]!);
  final lng = double.tryParse(m[2]!);
  if (lat == null || lng == null || lat.abs() > 90 || lng.abs() > 180) return null;
  return (lat: lat, lng: lng);
}

/// Reads an ISO 8601 string or epoch milliseconds. Returns null if bad.
DateTime? parseTime(Object? v) => switch (v) {
      String s => DateTime.tryParse(s),
      num n => _fromMs(n),
      _ => null,
    };

// DateTime accepts at most 8.64e15 ms from the epoch; larger or non-finite values are bad items.
DateTime? _fromMs(num ms) => ms.isFinite && ms.abs() <= 8.64e15
    ? DateTime.fromMillisecondsSinceEpoch(ms.round(), isUtc: true)
    : null;

/// Reads a number or a numeric string. Returns null if bad.
num? parseNum(Object? v) => switch (v) {
      num n => n,
      String s => num.tryParse(s.trim()),
      _ => null,
    };

/// Parses the semantic segments that Android and iOS share. Bad items are skipped.
TimelineData parseSegments(List<Object?> segments) {
  final visits = <Visit>[];
  final activities = <Activity>[];
  final paths = <TimelinePath>[];
  for (final s in segments) {
    if (s is! Map) continue;
    final start = parseTime(s['startTime']);
    final end = parseTime(s['endTime']);
    if (start == null || end == null) continue;
    final visit = s['visit'];
    final activity = s['activity'];
    final path = s['timelinePath'];
    if (visit is Map) {
      final top = visit['topCandidate'];
      final p = top is Map ? parsePoint(top['placeLocation']) : null;
      if (p != null) visits.add(Visit(start: start, end: end, lat: p.lat, lng: p.lng));
    } else if (activity is Map) {
      final a = parsePoint(activity['start']);
      final b = parsePoint(activity['end']);
      if (a != null && b != null) {
        activities.add(Activity(
          start: start,
          end: end,
          startLat: a.lat,
          startLng: a.lng,
          endLat: b.lat,
          endLng: b.lng,
        ));
      }
    } else if (path is List) {
      final points = <PathPoint>[];
      for (final item in path) {
        if (item is! Map) continue;
        final p = parsePoint(item['point']);
        // Android gives "time"; iOS gives minutes after the segment start.
        final t = parseTime(item['time']) ??
            _offsetTime(start, item['durationMinutesOffsetFromStartTime']);
        if (p != null && t != null) points.add(PathPoint(time: t, lat: p.lat, lng: p.lng));
      }
      if (points.isNotEmpty) paths.add(TimelinePath(start: start, end: end, points: points));
    }
  }
  return TimelineData(visits: visits, activities: activities, paths: paths);
}

DateTime? _offsetTime(DateTime start, Object? minutes) {
  final m = parseNum(minutes);
  if (m == null) return null;
  final t = _fromMs(start.millisecondsSinceEpoch + m * Duration.millisecondsPerMinute);
  return start.isUtc ? t : t?.toLocal();
}
