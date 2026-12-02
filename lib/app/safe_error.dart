import 'package:drift/native.dart' show SqliteException;

/// Log text for an error from the DB or the repository. Never the message:
/// `SqliteException.toString()` holds the bound parameters (user notes).
String safeError(Object? e) => e is SqliteException
    ? 'SqliteException(${e.extendedResultCode})'
    : '${e.runtimeType}';
