import 'errors.dart';
import 'geo_parse.dart';
import 'models.dart';

/// Parses the Android on-device export: {"semanticSegments": [...]}.
class AndroidTimelineParser implements TimelineParser {
  const AndroidTimelineParser();

  @override
  TimelineData parse(Object json) {
    final segments = json is Map ? json['semanticSegments'] : null;
    if (segments is! List) throw const UnsupportedTimelineFormat();
    return parseSegments(segments);
  }
}
