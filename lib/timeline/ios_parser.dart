import 'errors.dart';
import 'format_detector.dart';
import 'geo_parse.dart';
import 'models.dart';

/// Parses the iOS export: a top-level array of segments (shape is a best guess).
class IosTimelineParser implements TimelineParser {
  const IosTimelineParser();

  @override
  TimelineData parse(Object json) {
    if (json is! List || !isIosSegmentList(json)) throw const UnsupportedTimelineFormat();
    return parseSegments(json);
  }
}
