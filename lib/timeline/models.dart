/// A stay at one place.
class Visit {
  const Visit({required this.start, required this.end, required this.lat, required this.lng});
  final DateTime start;
  final DateTime end;
  final double lat;
  final double lng;
}

/// A move from one point to another.
class Activity {
  const Activity({
    required this.start,
    required this.end,
    required this.startLat,
    required this.startLng,
    required this.endLat,
    required this.endLng,
  });
  final DateTime start;
  final DateTime end;
  final double startLat;
  final double startLng;
  final double endLat;
  final double endLng;
}

/// One timed point of a [TimelinePath].
class PathPoint {
  const PathPoint({required this.time, required this.lat, required this.lng});
  final DateTime time;
  final double lat;
  final double lng;
}

/// A raw track of timed points.
class TimelinePath {
  const TimelinePath({required this.start, required this.end, required this.points});
  final DateTime start;
  final DateTime end;
  final List<PathPoint> points;
}

/// The result of one parse.
class TimelineData {
  const TimelineData({required this.visits, required this.activities, required this.paths});
  final List<Visit> visits;
  final List<Activity> activities;
  final List<TimelinePath> paths;
}

/// Parses decoded Timeline JSON into [TimelineData].
abstract interface class TimelineParser {
  TimelineData parse(Object json);
}
