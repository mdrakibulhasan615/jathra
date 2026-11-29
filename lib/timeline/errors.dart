/// Import failure. Text is fixed: it never holds location data or raw JSON (TL-09).
sealed class TimelineImportException implements Exception {
  const TimelineImportException(this.code, this.message);
  final String code;
  final String message;

  @override
  String toString() => 'TimelineImportException($code): $message';
}

/// The file is valid JSON but not a supported Timeline format.
final class UnsupportedTimelineFormat extends TimelineImportException {
  const UnsupportedTimelineFormat()
      : super('unsupported_format', 'This file is not a supported Timeline format.');
}

/// The file cannot be read or is not valid JSON.
final class MalformedTimelineFile extends TimelineImportException {
  const MalformedTimelineFile.unreadable() : super('unreadable', 'The file cannot be read.');
  const MalformedTimelineFile.invalidJson() : super('invalid_json', 'The file is not valid JSON.');
}
