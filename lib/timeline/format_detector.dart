/// An empty list, or a list with at least one Map item that has "startTime".
bool isIosSegmentList(List<Object?> json) =>
    json.isEmpty || json.any((s) => s is Map && s.containsKey('startTime'));

enum TimelineFormat { android, ios, legacyRecords, legacySemantic, unknown }

abstract final class TimelineFormatDetector {
  /// Finds the format from the top-level shape of decoded JSON.
  static TimelineFormat detect(Object? json) {
    if (json is List) return isIosSegmentList(json) ? TimelineFormat.ios : TimelineFormat.unknown;
    if (json is! Map) return TimelineFormat.unknown;
    if (json['semanticSegments'] is List) return TimelineFormat.android;
    if (json['locations'] is List) return TimelineFormat.legacyRecords;
    if (json['timelineObjects'] is List) return TimelineFormat.legacySemantic;
    return TimelineFormat.unknown;
  }
}
