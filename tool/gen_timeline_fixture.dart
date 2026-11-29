// Makes a large made-up Android Timeline file.
// Usage: dart run tool/gen_timeline_fixture.dart --segments N [out]
import 'dart:io';

/// Returns JSON text with [segments] fake segments (visit, activity, path in turn).
String buildLargeAndroid(int segments) {
  final b = StringBuffer('{"semanticSegments":[');
  for (var i = 0; i < segments; i++) {
    if (i > 0) b.write(',');
    final t = DateTime.utc(2024, 1, 1).add(Duration(minutes: i * 10));
    final s = t.toIso8601String();
    final e = t.add(const Duration(minutes: 9)).toIso8601String();
    final lat = 10 + (i % 1000) / 1000;
    final lng = 20 + (i % 1000) / 1000;
    final p = '$lat°, $lng°';
    final head = '{"startTime":"$s","endTime":"$e",';
    switch (i % 3) {
      case 0:
        b.write('$head"visit":{"topCandidate":{"placeLocation":{"latLng":"$p"}}}}');
      case 1:
        b.write('$head"activity":{"start":{"latLng":"$p"},"end":{"latLng":"$p"}}}');
      default:
        b.write('$head"timelinePath":[{"point":"$p","time":"$s"},{"point":"$p","time":"$e"}]}');
    }
  }
  return (b..write(']}')).toString();
}

void main(List<String> args) {
  final i = args.indexOf('--segments');
  final n = i >= 0 ? int.parse(args[i + 1]) : 100000;
  final out = i >= 0 && args.length > i + 2
      ? args[i + 2]
      : 'test/fixtures/timeline/generated/android_large.json';
  File(out)
    ..createSync(recursive: true)
    ..writeAsStringSync(buildLargeAndroid(n));
}
