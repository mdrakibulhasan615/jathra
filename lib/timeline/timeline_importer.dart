import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'android_parser.dart';
import 'errors.dart';
import 'format_detector.dart';
import 'ios_parser.dart';
import 'models.dart';

/// Reads, decodes and parses a Timeline file in a background isolate (TL-08).
/// Throws a [TimelineImportException] on failure.
Future<TimelineData> importTimelineFile(String path) => Isolate.run(() => _import(path));

TimelineData _import(String path) {
  final List<int> bytes;
  try {
    bytes = File(path).readAsBytesSync();
  } on FileSystemException {
    throw const MalformedTimelineFile.unreadable();
  }
  final Object? json;
  try {
    json = const Utf8Decoder().fuse(const JsonDecoder()).convert(bytes);
  } on FormatException {
    throw const MalformedTimelineFile.invalidJson();
  }
  return switch (TimelineFormatDetector.detect(json)) {
    TimelineFormat.android => const AndroidTimelineParser().parse(json!),
    TimelineFormat.ios => const IosTimelineParser().parse(json!),
    _ => throw const UnsupportedTimelineFormat(),
  };
}
